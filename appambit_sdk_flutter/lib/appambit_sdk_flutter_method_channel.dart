/// The method channel implementation of the AppAmbit SDK.
///
/// Apps do not use this library directly. The SDK registers the
/// implementation itself on first use.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'appambit_sdk_flutter_platform_interface.dart';

/// The [AppAmbitSdkFlutterPlatform] that talks to the native Android and
/// iOS SDKs over method channels.
class MethodChannelAppAmbitSdkFlutter extends AppAmbitSdkFlutterPlatform {
  /// The plugin's default method channel.
  @visibleForTesting
  final MethodChannel methodChannel = const MethodChannel(
    'appambit_sdk_flutter',
  );

  final MethodChannel _core = const MethodChannel('com.appambit/appambitcore');
  final MethodChannel _analytics = const MethodChannel(
    'com.appambit/analytics',
  );
  final MethodChannel _crashes = const MethodChannel('com.appambit/crashes');
  final MethodChannel _remoteConfig = const MethodChannel(
    'com.appambit/remoteconfig',
  );

  MethodChannelAppAmbitSdkFlutter._internal() : super() {
    AppAmbitSdkFlutterPlatform.instance = this;
  }

  /// Creates the implementation and sets it as
  /// [AppAmbitSdkFlutterPlatform.instance].
  static MethodChannelAppAmbitSdkFlutter createAndRegister() {
    return MethodChannelAppAmbitSdkFlutter._internal();
  }

  // Core
  @override
  Future<void> startCore({required String appKey}) async {
    await _core.invokeMethod('start', {'appKey': appKey});
  }

  // Breadcrumbs
  @override
  Future<void> addBreadcrumb(String name) {
    return _core.invokeMethod<void>('addBreadcrumb', {'name': name});
  }

  // Analytics
  @override
  Future<void> setUserId(String userId) async {
    await _analytics.invokeMethod('setUserId', {'userId': userId});
  }

  @override
  Future<void> setEmail(String email) async {
    await _analytics.invokeMethod('setEmail', {'email': email});
  }

  @override
  Future<void> clearToken() async {
    await _analytics.invokeMethod('clearToken');
  }

  @override
  Future<void> startSession() async {
    await _analytics.invokeMethod('startSession');
  }

  @override
  Future<void> endSession() async {
    await _analytics.invokeMethod('endSession');
  }

  @override
  Future<void> enableManualSession() async {
    await _analytics.invokeMethod('enableManualSession');
  }

  @override
  Future<void> trackEvent(String name, Map<String, String> properties) async {
    await _analytics.invokeMethod('trackEvent', {
      'name': name,
      'properties': properties,
    });
  }

  @override
  Future<void> generateTestEvent() async {
    await _analytics.invokeMethod('generateTestEvent');
  }

  // Crashes
  @override
  Future<bool> didCrashInLastSession() async {
    final res = await _crashes.invokeMethod<bool>('didCrashInLastSession');
    return res ?? false;
  }

  @override
  Future<void> generateTestCrash() async {
    await _crashes.invokeMethod('generateTestCrash');
  }

  @override
  Future<void> logError(Map<String, dynamic>? payload) async {
    await _crashes.invokeMethod('logError', payload);
  }

  @override
  Future<void> logErrorMessage(Map<String, dynamic> payload) {
    return _crashes.invokeMethod<void>('logErrorMessage', payload);
  }

  // Remote Config
  @override
  Future<bool> enable() async {
    final res = await _remoteConfig.invokeMethod<bool>('enable');
    return res ?? false;
  }

  @override
  Future<String?> getString(String key) async {
    return _remoteConfig.invokeMethod<String>('getString', {'key': key});
  }

  @override
  Future<bool> getBoolean(String key) async {
    final res = await _remoteConfig.invokeMethod<bool>('getBoolean', {
      'key': key,
    });
    return res ?? false;
  }

  @override
  Future<int> getLong(String key) async {
    final res = await _remoteConfig.invokeMethod<int>('getLong', {'key': key});
    return res ?? 0;
  }

  @override
  Future<double> getDouble(String key) async {
    final res = await _remoteConfig.invokeMethod<double>('getDouble', {
      'key': key,
    });
    return res ?? 0.0;
  }

  // Cms
  final MethodChannel _cms = const MethodChannel('com.appambit/cms');

  // Database
  final MethodChannel _db = const MethodChannel('com.appambit/db');

  // Cloud Code
  final MethodChannel _cloudCode = const MethodChannel(
    'com.appambit/cloudcode',
  );

  @override
  Future<Map<dynamic, dynamic>> dbExecute(
    String sql,
    List<Object?>? params,
  ) async {
    final res = await _db.invokeMethod<Map<dynamic, dynamic>>('execute', {
      'sql': sql,
      if (params != null && params.isNotEmpty) 'params': params,
    });
    return res ?? {};
  }

  @override
  Future<List<Map<dynamic, dynamic>>> dbBatch(
    List<Map<String, dynamic>> statements, {
    bool inTransaction = false,
  }) async {
    final res = await _db.invokeMethod<List<dynamic>>('batch', {
      'statements': statements,
      'inTransaction': inTransaction,
    });
    if (res == null) return [];
    return res.map((e) => Map<dynamic, dynamic>.from(e as Map)).toList();
  }

  @override
  Future<List<Map<String, dynamic>>> getCmsList({
    required String contentType,
    required List<Map<String, dynamic>> filters,
    int? page,
    int? perPage,
    String? orderBy,
    String? orderDir,
  }) async {
    final res = await _cms.invokeMethod<List<dynamic>>('getList', {
      'contentType': contentType,
      'filters': filters,
      'page': page,
      'perPage': perPage,
      'orderBy': orderBy,
      'orderDir': orderDir,
    });

    if (res == null) return [];

    return res.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  @override
  Future<Map<dynamic, dynamic>> cloudCodeCall({
    required String correlationId,
    required String function,
    required String method,
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final response = await _cloudCode
        .invokeMethod<Map<dynamic, dynamic>>('call', <String, dynamic>{
          'correlationId': correlationId,
          'function': function,
          'method': method,
          'query': query,
          'body': body,
          'headers': headers,
        });
    return response ?? <dynamic, dynamic>{};
  }

  @override
  Future<void> cloudCodeCancel(String correlationId) {
    return _cloudCode.invokeMethod<void>('cancel', {
      'correlationId': correlationId,
    });
  }
}

/// Sets [MethodChannelAppAmbitSdkFlutter] as
/// [AppAmbitSdkFlutterPlatform.instance], unless an implementation is
/// already set.
void registerMethodChannelImplementation() {
  try {
    final _ = AppAmbitSdkFlutterPlatform.instance;
    return;
    // ignore: empty_catches
  } on UnimplementedError {}

  MethodChannelAppAmbitSdkFlutter.createAndRegister();
}
