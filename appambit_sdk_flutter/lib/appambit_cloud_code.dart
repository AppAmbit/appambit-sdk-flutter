/// Call AppAmbit Cloud Code HTTP functions from your app.
///
/// Cloud Code functions are serverless functions hosted by AppAmbit. Give a
/// function an enabled HTTP trigger and a slug in the AppAmbit dashboard,
/// start the SDK with `AppAmbitSdk.start`, then call it by slug with
/// [CloudCode.call] (dynamic JSON) or [CloudCode.callTyped] (converted to
/// your own type).
///
/// ```dart
/// import 'package:appambit_sdk_flutter/appambit_sdk_flutter.dart';
///
/// final request = CloudCode.call('hello', body: {'name': 'Ada'});
/// try {
///   final response = await request.future;
///   print('HTTP ${response.statusCode}: ${response.data}');
/// } on CloudCodeError catch (error) {
///   print('${error.code}: ${error.message}');
/// }
/// ```
///
/// Calls are not queued for offline upload and are not retried. See the
/// [Cloud Code guide](https://docs.appambit.com/sdk-guides/cloud-code/) for
/// function setup, triggers and backend examples.
library;

import 'dart:async';

import 'package:flutter/services.dart';

import 'appambit_sdk_flutter_method_channel.dart' as impl;
import 'appambit_sdk_flutter_platform_interface.dart';

/// The HTTP method used to call a Cloud Code function.
enum CloudCodeHttpMethod {
  /// `GET`.
  get('GET'),

  /// `POST`, the default for [CloudCode.call].
  post('POST'),

  /// `PUT`.
  put('PUT'),

  /// `PATCH`.
  patch('PATCH'),

  /// `DELETE`.
  delete('DELETE');

  const CloudCodeHttpMethod(this.wireName);

  /// The method name as sent over HTTP, such as `GET`.
  final String wireName;
}

/// Why a Cloud Code call failed. See [CloudCodeError.code].
enum CloudCodeErrorCode {
  /// The SDK was not started. Call `AppAmbitSdk.start` first.
  notInitialized,

  /// The function slug is missing or not valid.
  invalidFunction,

  /// The HTTP method is not valid.
  invalidMethod,

  /// A query parameter is not valid.
  invalidQuery,

  /// The request body could not be encoded as JSON.
  invalidBody,

  /// A header is not valid, for example one the SDK sets itself to route the
  /// call. [CloudCodeError.header] names it.
  invalidHeader,

  /// The response was not of the expected type.
  invalidResponseType,

  /// The call was cancelled with [CloudCodeRequest.cancel].
  cancelled,

  /// The device has no network connection.
  networkUnavailable,

  /// The call took longer than its timeout.
  timedOut,

  /// The function URL could not be built.
  invalidUrl,

  /// The network request failed.
  transport,

  /// The response could not be decoded, or the `fromJson` given to
  /// [CloudCode.callTyped] threw.
  decoding,

  /// The function answered with an HTTP error status. See
  /// [CloudCodeError.statusCode] and [CloudCodeError.body].
  http,

  /// The native bridge rejected the platform-channel call itself (e.g. a
  /// missing `correlationId`) before ever reaching the native Cloud Code SDK.
  badArgs,

  /// An error the SDK does not recognise.
  unknown,
}

/// The response of a [CloudCode.call].
class CloudCodeResponse {
  /// The decoded JSON body: a `Map<String, dynamic>`, a `List`, a `String`,
  /// a `num`, a `bool`, or `null` for an empty body.
  final Object? data;

  /// The HTTP status code.
  final int? statusCode;

  /// The server's id for this request. Include it when reporting a problem
  /// with a call.
  final String? requestId;

  /// The response headers.
  final Map<String, String> headers;

  /// Creates a response. Responses normally come from [CloudCode.call].
  const CloudCodeResponse({
    required this.data,
    required this.statusCode,
    required this.requestId,
    required this.headers,
  });
}

/// The response of a [CloudCode.callTyped], with the body converted to [T].
class CloudCodeResult<T> {
  /// The body converted with the `fromJson` given to [CloudCode.callTyped],
  /// or `null` when the body was empty.
  final T? data;

  /// The HTTP status code.
  final int? statusCode;

  /// The server's id for this request. Include it when reporting a problem
  /// with a call.
  final String? requestId;

  /// The response headers.
  final Map<String, String> headers;

  /// Creates a result. Results normally come from [CloudCode.callTyped].
  const CloudCodeResult({
    required this.data,
    required this.statusCode,
    required this.requestId,
    required this.headers,
  });
}

/// The error a Cloud Code call fails with.
///
/// Every failure of [CloudCode.call] and [CloudCode.callTyped], including
/// cancellation and timeouts, completes [CloudCodeRequest.future] with a
/// [CloudCodeError]. Switch on [code] to handle each case.
///
/// ```dart
/// try {
///   await CloudCode.call('hello').future;
/// } on CloudCodeError catch (error) {
///   if (error.code == CloudCodeErrorCode.http) {
///     print('HTTP ${error.statusCode}: ${error.body}');
///   }
/// }
/// ```
class CloudCodeError implements Exception {
  /// What kind of failure this is.
  final CloudCodeErrorCode code;

  /// A readable description of the failure.
  final String message;

  /// The slug of the function that was called, when known.
  final String? function;

  /// The rejected header, for [CloudCodeErrorCode.invalidHeader].
  final String? header;

  /// The HTTP status code, when the function answered.
  final int? statusCode;

  /// The decoded error body, when the function answered with one.
  final Object? body;

  /// The error body as raw text, when the function answered with one.
  final String? rawBody;

  /// The server's id for the request, when known.
  ///
  /// When the call fails because of the `timeout` passed to [CloudCode.call],
  /// it holds an id generated on the device instead, which does not appear in
  /// server logs.
  final String? requestId;

  /// Creates an error with the given [code] and [message].
  const CloudCodeError({
    required this.code,
    required this.message,
    this.function,
    this.header,
    this.statusCode,
    this.body,
    this.rawBody,
    this.requestId,
  });

  /// The error for a call cancelled with [CloudCodeRequest.cancel].
  factory CloudCodeError.cancelled() {
    return const CloudCodeError(
      code: CloudCodeErrorCode.cancelled,
      message: 'Cloud Code request was cancelled.',
    );
  }

  /// The error for a request body that is not valid JSON, caused by
  /// [cause].
  factory CloudCodeError.invalidBody(Object cause) {
    return CloudCodeError(
      code: CloudCodeErrorCode.invalidBody,
      message: 'The Cloud Code body is not valid JSON: $cause',
    );
  }

  /// The error for a network failure caused by [cause].
  factory CloudCodeError.transport(Object cause) {
    return CloudCodeError(
      code: CloudCodeErrorCode.transport,
      message: 'Cloud Code network request failed: $cause',
    );
  }

  /// The error for a response that could not be decoded, caused by
  /// [cause].
  factory CloudCodeError.decoding(Object cause) {
    return CloudCodeError(
      code: CloudCodeErrorCode.decoding,
      message: 'Cloud Code response could not be decoded: $cause',
    );
  }

  /// Converts an [error] reported by the native SDK.
  factory CloudCodeError.fromPlatformException(PlatformException error) {
    final details = _asStringKeyedMap(error.details);
    final rawCode = details['code'] ?? error.code;
    return CloudCodeError(
      code: _errorCodeFromWire(rawCode),
      message:
          (details['message'] ?? error.message ?? 'Cloud Code request failed')
              .toString(),
      function: details['function'] as String?,
      header: details['header'] as String?,
      statusCode: _asInt(details['statusCode']),
      body: _normalizeValue(details['body']),
      rawBody: details['rawBody'] as String?,
      requestId: details['requestId'] as String?,
    );
  }

  @override
  String toString() {
    final status = statusCode == null ? '' : ' status=$statusCode';
    final request = requestId == null ? '' : ' requestId=$requestId';
    return 'CloudCodeError(${code.name}$status$request): $message';
  }
}

/// A pending Cloud Code call that can be awaited or cancelled.
///
/// Returned by [CloudCode.call] and [CloudCode.callTyped]. Await [future]
/// for the response, or call [cancel] to stop waiting, for example when the
/// widget that started the call is disposed.
class CloudCodeRequest<T> {
  /// Completes with the response, or with a [CloudCodeError] if the call
  /// fails, times out or is cancelled.
  final Future<T> future;
  final Future<void> Function() _cancelNative;
  final Completer<T> _completer;
  bool _completed = false;
  bool _cancelRequested = false;

  CloudCodeRequest._internal(this.future, this._completer, this._cancelNative);

  factory CloudCodeRequest._create(
    Future<T> operation,
    Future<void> Function() cancelNative,
  ) {
    final completer = Completer<T>();
    final request = CloudCodeRequest<T>._internal(
      completer.future,
      completer,
      cancelNative,
    );

    // `request.future` (== completer.future) is not necessarily awaited by
    // the caller - e.g. firing a request and cancelling it in dispose()
    // without awaiting the result. Without an observer here, an error (most
    // commonly CloudCodeError.cancelled() from cancel()) would surface as an
    // uncaught async error in the current Zone, and once AppAmbitSdk.start()
    // has installed its PlatformDispatcher.onError hook, get auto-reported
    // to the dashboard as a customer app error. ignore() only marks the
    // future as observed; real callers that do await/listen still receive
    // the error normally through their own subscription.
    request.future.ignore();

    operation.then(
      request._complete,
      onError: (Object error, StackTrace stack) {
        request._completeError(error, stack);
      },
    );
    return request;
  }

  /// Cancels the call if it is still pending.
  ///
  /// [future] completes at once with a [CloudCodeError] whose code is
  /// [CloudCodeErrorCode.cancelled], and the native request is cancelled.
  /// Does nothing if the call has already finished or been cancelled.
  Future<void> cancel() async {
    if (_completed || _cancelRequested) return;
    _cancelRequested = true;
    _completed = true;
    _completer.completeError(CloudCodeError.cancelled());
    await _cancelNative();
  }

  void _complete(T value) {
    if (_completed) return;
    _completed = true;
    _completer.complete(value);
  }

  void _completeError(Object error, StackTrace stack) {
    if (_completed) return;
    _completed = true;
    _completer.completeError(error, stack);
  }
}

/// Entry point for calling Cloud Code HTTP functions.
///
/// See the library overview for setup.
class CloudCode {
  CloudCode._();

  static int _requestSequence = 0;

  /// Calls the Cloud Code function whose HTTP trigger slug is [function].
  ///
  /// [method] defaults to `POST`. [query] is added to the URL, [body] is sent
  /// as JSON, and [headers] are added to the request. The SDK also sets the
  /// headers AppAmbit needs to route the call to your function, and those
  /// cannot be overridden.
  ///
  /// The native SDK gives up after 60 seconds. Pass a shorter [timeout] to
  /// give up sooner. It cannot extend that limit. On timeout the call fails
  /// with [CloudCodeErrorCode.timedOut] and the native request is cancelled.
  ///
  /// Returns at once. Await [CloudCodeRequest.future] for the
  /// [CloudCodeResponse]. Any failure completes it with a [CloudCodeError].
  ///
  /// ```dart
  /// final request = CloudCode.call(
  ///   'orders',
  ///   method: CloudCodeHttpMethod.get,
  ///   query: {'status': 'open'},
  ///   timeout: const Duration(seconds: 10),
  /// );
  /// final response = await request.future;
  /// ```
  static CloudCodeRequest<CloudCodeResponse> call(
    String function, {
    CloudCodeHttpMethod method = CloudCodeHttpMethod.post,
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    impl.registerMethodChannelImplementation();

    // Internal only - never returned to callers. Needed because MethodChannel
    // is a stateless RPC: unlike the native SDKs (which cancel by holding a
    // token/Task object reference), Dart has to hand the native bridge a
    // string key it can use to find this call again on cancel(). Distinct
    // from CloudCodeResponse.requestId, which is the server's request id.
    final correlationId = _nextCorrelationId();
    final snapshot = _snapshotRequest(query, body, headers);
    if (snapshot.error != null) {
      return CloudCodeRequest._create(
        Future<CloudCodeResponse>.error(snapshot.error!),
        () async {},
      );
    }

    final platform = AppAmbitSdkFlutterPlatform.instance;
    Future<void> cancelNative() => platform.cloudCodeCancel(correlationId);
    var operation = _invoke(
      platform.cloudCodeCall(
        correlationId: correlationId,
        function: function,
        method: method.wireName,
        query: snapshot.query,
        body: snapshot.body,
        headers: snapshot.headers,
      ),
    );

    if (timeout != null) {
      operation = operation.timeout(
        timeout,
        onTimeout: () {
          unawaited(cancelNative());
          throw CloudCodeError(
            code: CloudCodeErrorCode.timedOut,
            message: 'Cloud Code request timed out after $timeout.',
            function: function,
            requestId: correlationId,
          );
        },
      );
    }

    return CloudCodeRequest._create(operation, cancelNative);
  }

  /// Calls a Cloud Code function like [call] and converts the response body
  /// to [T] with [fromJson].
  ///
  /// [fromJson] receives the decoded JSON body and is not called when the
  /// body is empty. If it throws, the call fails with
  /// [CloudCodeErrorCode.decoding].
  ///
  /// ```dart
  /// // The function returns {"number": 42}.
  /// final result = await CloudCode.callTyped<int>(
  ///   'lucky-number',
  ///   fromJson: (value) => (value as Map)['number'] as int,
  /// ).future;
  /// print(result.data); // 42
  /// ```
  static CloudCodeRequest<CloudCodeResult<T>> callTyped<T>(
    String function, {
    CloudCodeHttpMethod method = CloudCodeHttpMethod.post,
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    Duration? timeout,
    required T Function(Object? value) fromJson,
  }) {
    final request = call(
      function,
      method: method,
      query: query,
      body: body,
      headers: headers,
      timeout: timeout,
    );

    final typedOperation = request.future.then((response) {
      if (response.data == null) {
        return CloudCodeResult<T>(
          data: null,
          statusCode: response.statusCode,
          requestId: response.requestId,
          headers: response.headers,
        );
      }

      try {
        return CloudCodeResult<T>(
          data: fromJson(response.data),
          statusCode: response.statusCode,
          requestId: response.requestId,
          headers: response.headers,
        );
      } catch (error) {
        throw CloudCodeError.decoding(error);
      }
    });

    return CloudCodeRequest._create(typedOperation, request.cancel);
  }

  static Future<CloudCodeResponse> _invoke(
    Future<Map<dynamic, dynamic>> operation,
  ) async {
    try {
      final raw = await operation;
      final map = _asStringKeyedMap(raw);
      return CloudCodeResponse(
        data: _normalizeValue(map['data']),
        statusCode: _asInt(map['statusCode']),
        requestId: map['requestId'] as String?,
        headers: _asStringMap(map['headers']),
      );
    } on PlatformException catch (error) {
      throw CloudCodeError.fromPlatformException(error);
    } catch (error) {
      throw CloudCodeError.transport(error);
    }
  }

  static String _nextCorrelationId() {
    _requestSequence = (_requestSequence + 1) & 0x7fffffff;
    return 'flutter-${DateTime.now().microsecondsSinceEpoch}-$_requestSequence';
  }
}

class _RequestSnapshot {
  final Map<String, String>? query;
  final Map<String, dynamic>? body;
  final Map<String, String>? headers;
  final CloudCodeError? error;

  const _RequestSnapshot({this.query, this.body, this.headers, this.error});
}

_RequestSnapshot _snapshotRequest(
  Map<String, String>? query,
  Map<String, dynamic>? body,
  Map<String, String>? headers,
) {
  try {
    final copiedBody = body == null ? null : _snapshotMap(body);
    return _RequestSnapshot(
      query: query == null ? null : Map<String, String>.from(query),
      body: copiedBody,
      headers: headers == null ? null : Map<String, String>.from(headers),
    );
  } catch (error) {
    return _RequestSnapshot(error: CloudCodeError.invalidBody(error));
  }
}

Map<String, dynamic> _snapshotMap(Map<String, dynamic> value) {
  return value.map((key, item) {
    if (key.isEmpty) throw ArgumentError('JSON object keys cannot be empty');
    return MapEntry(key, _snapshotJsonValue(item));
  });
}

Object? _snapshotJsonValue(Object? value) {
  if (value == null || value is String || value is bool || value is num) {
    return value;
  }
  if (value is List) {
    return value.map(_snapshotJsonValue).toList(growable: false);
  }
  if (value is Map) {
    final result = <String, dynamic>{};
    for (final entry in value.entries) {
      if (entry.key is! String || (entry.key as String).isEmpty) {
        throw ArgumentError('JSON object keys must be non-empty strings');
      }
      result[entry.key as String] = _snapshotJsonValue(entry.value);
    }
    return result;
  }
  throw ArgumentError('Unsupported JSON value: ${value.runtimeType}');
}

Map<String, dynamic> _asStringKeyedMap(Object? value) {
  if (value is! Map) return <String, dynamic>{};
  return value.map<String, dynamic>((key, item) {
    return MapEntry(key.toString(), _normalizeValue(item));
  });
}

Map<String, String> _asStringMap(Object? value) {
  final map = _asStringKeyedMap(value);
  return map.map((key, item) => MapEntry(key, item?.toString() ?? ''));
}

Object? _normalizeValue(Object? value) {
  if (value is Map) return _asStringKeyedMap(value);
  if (value is List) return value.map(_normalizeValue).toList(growable: false);
  return value;
}

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

CloudCodeErrorCode _errorCodeFromWire(Object? value) {
  final normalized = value
      ?.toString()
      .replaceAll('-', '_')
      .replaceAll('.', '_')
      .toUpperCase();
  switch (normalized) {
    case 'NOT_INITIALIZED':
      return CloudCodeErrorCode.notInitialized;
    case 'INVALID_FUNCTION':
      return CloudCodeErrorCode.invalidFunction;
    case 'INVALID_METHOD':
      return CloudCodeErrorCode.invalidMethod;
    case 'INVALID_QUERY':
      return CloudCodeErrorCode.invalidQuery;
    case 'INVALID_BODY':
      return CloudCodeErrorCode.invalidBody;
    case 'INVALID_HEADER':
      return CloudCodeErrorCode.invalidHeader;
    case 'INVALID_RESPONSE_TYPE':
      return CloudCodeErrorCode.invalidResponseType;
    case 'CANCELLED':
      return CloudCodeErrorCode.cancelled;
    case 'NETWORK_UNAVAILABLE':
      return CloudCodeErrorCode.networkUnavailable;
    case 'TIMED_OUT':
      return CloudCodeErrorCode.timedOut;
    case 'INVALID_URL':
      return CloudCodeErrorCode.invalidUrl;
    case 'TRANSPORT':
      return CloudCodeErrorCode.transport;
    case 'DECODING':
      return CloudCodeErrorCode.decoding;
    case 'HTTP':
      return CloudCodeErrorCode.http;
    case 'BAD_ARGS':
      return CloudCodeErrorCode.badArgs;
    default:
      return CloudCodeErrorCode.unknown;
  }
}
