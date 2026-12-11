/// The AppAmbit SDK for Flutter: analytics, events, error logging, crash
/// reporting, Remote Config, CMS, cloud database and Cloud Code.
///
/// Import this library to get everything. Start the SDK once, before
/// `runApp`, with the app key from the AppAmbit dashboard:
///
/// ```dart
/// import 'package:appambit_sdk_flutter/appambit_sdk_flutter.dart';
///
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await AppAmbitSdk.start(appKey: '<YOUR-APPKEY>');
///   runApp(const MyApp());
/// }
/// ```
///
/// Then use:
///
/// * [AppAmbitSdk] for sessions, events, error logging, crashes and Remote
///   Config.
/// * [AppAmbitCms] to read headless CMS content.
/// * [AppAmbitDb] to query the cloud database linked to the app.
/// * [CloudCode] to call Cloud Code HTTP functions.
///
/// Product documentation lives at
/// [docs.appambit.com](https://docs.appambit.com).
library;

import 'dart:async';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'appambit_sdk_flutter_method_channel.dart' as impl;
import 'appambit_sdk_flutter_platform_interface.dart';
export 'appambit_cloud_code.dart';
export 'appambit_cms.dart';
export 'appambit_db.dart';

/// Core AppAmbit SDK: start-up, sessions, events, errors, crashes and
/// Remote Config.
///
/// All members are static. Call [start] once before anything else.
///
/// An instance is a [NavigatorObserver] that records screen changes as
/// breadcrumbs, which appear alongside errors and crashes in the dashboard.
/// Add one to your app's navigator observers:
///
/// ```dart
/// MaterialApp(
///   navigatorObservers: [AppAmbitSdk()],
///   home: const HomePage(),
/// );
/// ```
class AppAmbitSdk extends NavigatorObserver {
  static bool _hooksInstalled = false;
  static RawReceivePort? _isolateErrorPort;
  static bool _firstNavigationIgnored = false;

  static final Map<int, int> _recentErrorDigests = <int, int>{};
  static const int _dedupeTtlMs = 3000;
  static final Map<int, DateTime> _recentAutomaticErrorSignatures =
      <int, DateTime>{};
  static const Duration _automaticErrorCooldown = Duration(
    milliseconds: _dedupeTtlMs,
  );

  /// Creates a navigator observer that records screen changes as
  /// breadcrumbs. Add it to `MaterialApp.navigatorObservers`.
  AppAmbitSdk();

  static void _ensureRegistered() {
    impl.registerMethodChannelImplementation();
  }

  /// Records a `Push` breadcrumb for a new page route.
  ///
  /// The app's first route is not recorded.
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);

    if (!_isPageRoute(route)) return;
    if (!_firstNavigationIgnored) {
      _firstNavigationIgnored = true;
      return;
    }

    AppAmbitSdkFlutterPlatform.instance.addBreadcrumb(
      'Push ${_describeRoute(route)}',
    );
  }

  /// Records a `Replaced` breadcrumb when a page route is replaced.
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);

    if (!_isPageRoute(newRoute)) return;

    AppAmbitSdkFlutterPlatform.instance.addBreadcrumb(
      'Replaced $oldRoute - $newRoute',
    );
  }

  /// Records a `Pop` breadcrumb when a page route is popped.
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);

    if (!_isPageRoute(route)) return;

    AppAmbitSdkFlutterPlatform.instance.addBreadcrumb(
      'Pop ${_describeRoute(route)}',
    );
  }

  /// Starts the SDK with the [appKey] from the AppAmbit dashboard.
  ///
  /// Call it once, after `WidgetsFlutterBinding.ensureInitialized()` and
  /// before `runApp`. It also installs handlers that report uncaught Flutter,
  /// platform and isolate errors automatically. Any `FlutterError.onError`
  /// handler set before this call is still called.
  static Future<void> start({required String appKey}) async {
    _ensureRegistered();
    await AppAmbitSdkFlutterPlatform.instance.startCore(appKey: appKey);
    _installGlobalErrorHooks();
  }

  /// Associates later sessions, events and errors with [userId].
  static Future<void> setUserId(String userId) {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.setUserId(userId);
  }

  /// Associates later sessions, events and errors with the user's [email].
  static Future<void> setEmail(String email) {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.setEmail(email);
  }

  /// Clears the SDK's current authentication token.
  static Future<void> clearToken() {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.clearToken();
  }

  /// Starts a session when manual session control is on.
  ///
  /// See [enableManualSession].
  static Future<void> startSession() {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.startSession();
  }

  /// Ends the current session when manual session control is on.
  ///
  /// See [enableManualSession].
  static Future<void> endSession() {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.endSession();
  }

  /// Turns off automatic session tracking, so sessions start and end only
  /// when you call [startSession] and [endSession].
  static Future<void> enableManualSession() {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.enableManualSession();
  }

  /// Tracks a custom event called [name], with optional [properties].
  ///
  /// ```dart
  /// await AppAmbitSdk.trackEvent('purchase', {'plan': 'pro', 'source': 'paywall'});
  /// ```
  static Future<void> trackEvent(String name, Map<String, String> properties) {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.trackEvent(name, properties);
  }

  /// Sends a test event, to check that events reach the dashboard.
  static Future<void> generateTestEvent() {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.generateTestEvent();
  }

  /// Whether the app crashed during the previous session.
  static Future<bool> didCrashInLastSession() {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.didCrashInLastSession();
  }

  /// Crashes the app on purpose, to check crash reporting.
  ///
  /// The crash report is sent the next time the app starts. Never call this
  /// in production.
  static Future<void> generateTestCrash() {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.generateTestCrash();
  }

  /// Logs a handled error to AppAmbit.
  ///
  /// Pass a [message], an [exception] with its [stackTrace], or both.
  /// [properties] adds context. When [classFqn], [fileName] and [lineNumber]
  /// are left out, they are inferred from the stack trace.
  ///
  /// ```dart
  /// // Message only.
  /// await AppAmbitSdk.logError(message: 'Payment form failed to load');
  ///
  /// // Caught exception.
  /// try {
  ///   await checkout();
  /// } catch (e, st) {
  ///   await AppAmbitSdk.logError(
  ///     exception: e,
  ///     stackTrace: st,
  ///     properties: {'cart_id': cartId},
  ///   );
  /// }
  /// ```
  ///
  /// Uncaught errors are reported automatically after [start], so there is
  /// no need to log them here. The same exception logged more than once within
  /// a few seconds is reported once.
  static Future<void> logError({
    String? message,
    Object? exception,
    StackTrace? stackTrace,
    Map<String, String>? properties,
    String? classFqn,
    String? fileName,
    int? lineNumber,
  }) {
    _ensureRegistered();

    final String? messageStr = (message != null && message.isNotEmpty)
        ? message
        : _stringify(exception);

    final StackTrace effectiveStack =
        stackTrace ??
        (exception is Error && exception.stackTrace != null
            ? exception.stackTrace!
            : StackTrace.current);

    final String? stackStr = _normalizeStackTrace(exception, effectiveStack);

    final Map<String, dynamic> payload = {};

    if (messageStr != null && messageStr.isNotEmpty) {
      payload['message'] = messageStr;
    }
    if (stackStr != null && stackStr.isNotEmpty) {
      payload['stackTrace'] = stackStr;
    }
    if (properties != null && properties.isNotEmpty) {
      payload['properties'] = properties;
    }

    final _CallSite inferred = _inferCallSite(effectiveStack);

    final String? finalClassFqn = (classFqn != null && classFqn.isNotEmpty)
        ? classFqn
        : inferred.classFqn;

    final String? finalFileName = (fileName != null && fileName.isNotEmpty)
        ? fileName
        : inferred.filePath;

    final int? finalLine = lineNumber ?? inferred.lineNumber;

    if (finalClassFqn != null && finalClassFqn.isNotEmpty) {
      payload['classFqn'] = finalClassFqn;
    }
    if (finalFileName != null && finalFileName.isNotEmpty) {
      payload['fileName'] = finalFileName;
    }
    if (finalLine != null) {
      payload['lineNumber'] = finalLine;
    }

    if (payload.isEmpty) return Future.value();

    final bool userProvidedMessage = message != null && message.isNotEmpty;

    // Only dedupe calls that actually carry caller-supplied exception/stack
    // context (this is what _reportAutomaticError always passes). stackStr
    // itself is NOT a reliable signal here: effectiveStack falls back to
    // StackTrace.current when neither exception nor stackTrace is given, so
    // a pure message-only call would otherwise always look "exception-like"
    // and get silently deduped against any other identical message fired
    // within the cooldown window - e.g. firing the same explicit logError
    // message N times in a burst would drop all but the first.
    final bool hasExceptionLike = exception != null || stackTrace != null;
    if (hasExceptionLike) {
      final int digest = _computeDigest(
        exception: exception,
        message: messageStr,
        stackStr: stackStr,
      );
      if (_isDuplicateDigest(digest)) {
        return Future.value();
      }
    }

    if (userProvidedMessage) {
      return AppAmbitSdkFlutterPlatform.instance.logErrorMessage(payload);
    } else if ((exception != null) ||
        (stackStr != null && stackStr.isNotEmpty)) {
      return AppAmbitSdkFlutterPlatform.instance.logError(payload);
    } else {
      return Future.value();
    }
  }

  static String? _stringify(Object? value) {
    if (value == null) return null;
    try {
      return value.toString();
    } catch (_) {
      return '(${value.runtimeType})';
    }
  }

  static String? _normalizeStackTrace(
    Object? exception,
    StackTrace? stackTrace,
  ) {
    final StackTrace? st =
        stackTrace ?? (exception is Error ? exception.stackTrace : null);
    return st?.toString();
  }

  static void _installGlobalErrorHooks() {
    if (_hooksInstalled) return;
    _hooksInstalled = true;

    final originalFlutterOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final Object error = details.exception;
      final StackTrace stack = details.stack ?? StackTrace.current;
      _reportAutomaticError(error, stack);
      try {
        originalFlutterOnError?.call(details);
      } catch (_) {}
      try {
        FlutterError.presentError(details);
      } catch (_) {}
    };

    ui.PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      _reportAutomaticError(error, stack);
      return true;
    };

    _isolateErrorPort = RawReceivePort((dynamic pair) {
      final List<dynamic> errorAndStack = pair as List<dynamic>;
      final Object error = errorAndStack.first;
      final StackTrace stack = StackTrace.fromString(
        errorAndStack.last as String,
      );
      _reportAutomaticError(error, stack);
    });
    Isolate.current.addErrorListener(_isolateErrorPort!.sendPort);
  }

  // Framework failures can fan out through multiple hooks during one action,
  // re-reporting the same error repeatedly. Throttle by error signature
  // (type + message) rather than globally, so an unrelated error that
  // happens to occur moments later is still reported.
  static void _reportAutomaticError(Object error, StackTrace stack) {
    final now = DateTime.now();
    final signature = _automaticErrorSignature(error);
    final last = _recentAutomaticErrorSignatures[signature];
    if (last != null && now.difference(last) < _automaticErrorCooldown) {
      return;
    }
    _recentAutomaticErrorSignatures[signature] = now;
    _recentAutomaticErrorSignatures.removeWhere(
      (_, t) => now.difference(t) >= _automaticErrorCooldown,
    );

    unawaited(
      logError(exception: error, stackTrace: stack).catchError((Object _) {}),
    );
  }

  static int _automaticErrorSignature(Object error) {
    return Object.hash(error.runtimeType, error.toString());
  }

  static int _computeDigest({
    Object? exception,
    String? message,
    String? stackStr,
  }) {
    final String a = exception?.runtimeType.toString() ?? '';
    final String b = (exception?.toString() ?? message ?? '').trim();
    final String c = (stackStr ?? '').split('\n').take(20).join('|');
    return Object.hashAll([a, b, c]);
  }

  static bool _isDuplicateDigest(int d) {
    final int now = DateTime.now().millisecondsSinceEpoch;
    _recentErrorDigests.removeWhere((_, t) => (now - t) > _dedupeTtlMs);
    final bool seen = _recentErrorDigests.containsKey(d);
    if (!seen) _recentErrorDigests[d] = now;
    return seen;
  }

  /// Turns on Remote Config.
  ///
  /// Call it before [start]. Read values with [getString], [getBoolean],
  /// [getLong] and [getDouble].
  static Future<bool> enableConfig() {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.enable();
  }

  /// The Remote Config string value for [key]. May be `null` when the key
  /// has no value.
  ///
  /// Requires [enableConfig].
  static Future<String?> getString(String key) {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.getString(key);
  }

  /// The Remote Config boolean value for [key], or `false` when there is
  /// none.
  ///
  /// Requires [enableConfig].
  static Future<bool> getBoolean(String key) {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.getBoolean(key);
  }

  /// The Remote Config integer value for [key], or `0` when there is none.
  ///
  /// Requires [enableConfig].
  static Future<int> getLong(String key) {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.getLong(key);
  }

  /// The Remote Config decimal value for [key], or `0.0` when there is
  /// none.
  ///
  /// Requires [enableConfig].
  static Future<double> getDouble(String key) {
    _ensureRegistered();
    return AppAmbitSdkFlutterPlatform.instance.getDouble(key);
  }
}

class _CallSite {
  final String? classFqn;
  final String? filePath;
  final int? lineNumber;
  const _CallSite({this.classFqn, this.filePath, this.lineNumber});
}

_CallSite _inferCallSite(StackTrace stack) {
  final lines = stack.toString().split('\n');
  final skipPrefixes = <String>[
    'dart:',
    'package:flutter/',
    'package:flutter_test/',
    'package:appambit_sdk_flutter/',
    'package:appambit_sdk/',
  ];

  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    final m = RegExp(
      r'^\#\d+\s+([^\s]+)\s+\((.+):(\d+)(?::\d+)?\)$',
    ).firstMatch(line);
    if (m == null) continue;
    final symbol = m.group(1) ?? '';
    final loc = m.group(2) ?? '';
    final ln = int.tryParse(m.group(3) ?? '');
    bool skip = false;
    for (final p in skipPrefixes) {
      if (loc.startsWith(p)) {
        skip = true;
        break;
      }
    }
    if (skip) continue;
    if (symbol.startsWith('AppAmbitSdk.') || symbol.contains('.logError')) {
      continue;
    }
    final filePath = _normalizePath(loc);
    final inferredClass =
        _symbolToClass(symbol) ?? _fallbackClassFromPath(filePath);
    return _CallSite(
      classFqn: inferredClass,
      filePath: filePath,
      lineNumber: ln,
    );
  }

  return const _CallSite();
}

String _normalizePath(String loc) {
  if (loc.startsWith('file:')) {
    try {
      return Uri.parse(loc).toFilePath();
    } catch (_) {
      return loc;
    }
  }
  return loc;
}

String? _symbolToClass(String symbol) {
  if (symbol.contains('.')) {
    final head = symbol.split('.').first;
    final cleaned = head.replaceAll('<anonymous closure>', '').trim();
    if (cleaned.isNotEmpty) return cleaned;
  }
  return null;
}

String? _fallbackClassFromPath(String path) {
  final slash = path.lastIndexOf('/');
  final back = path.lastIndexOf('\\');
  final idx = slash > back ? slash : back;
  final base = idx >= 0 ? path.substring(idx + 1) : path;
  final dot = base.lastIndexOf('.');
  final name = dot > 0 ? base.substring(0, dot) : base;
  return name.isNotEmpty ? name : null;
}

String? _getRouteName(Route<dynamic>? route) {
  return route?.settings.name;
}

String _describeRoute(Route<dynamic>? route) {
  return _getRouteName(route) ?? route?.runtimeType.toString() ?? 'unknown';
}

bool _isPageRoute(Route<dynamic>? route) {
  return route is PageRoute;
}
