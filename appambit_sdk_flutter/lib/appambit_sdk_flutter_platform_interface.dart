/// The platform interface behind the AppAmbit SDK.
///
/// Apps do not use this library: use `AppAmbitSdk`, `AppAmbitCms`,
/// `AppAmbitDb` and `CloudCode` from
/// `package:appambit_sdk_flutter/appambit_sdk_flutter.dart` instead. It is
/// public so that tests can replace [AppAmbitSdkFlutterPlatform.instance]
/// with a fake.
library;

import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// The interface each platform implementation of the AppAmbit SDK provides.
///
/// Each method mirrors a public SDK call and throws [UnimplementedError]
/// until an implementation overrides it. Extend this class (do not
/// implement it) to create a fake for tests.
abstract class AppAmbitSdkFlutterPlatform extends PlatformInterface {
  /// Creates an implementation. Subclasses must call this constructor.
  AppAmbitSdkFlutterPlatform() : super(token: _token);

  static final Object _token = Object();

  static AppAmbitSdkFlutterPlatform _instance = throw UnimplementedError(
    'No platform implementation found. Set AppAmbitSdkFlutterPlatform.instance in the platform-specific code.',
  );

  /// The implementation in use.
  ///
  /// The SDK sets it to the method channel implementation on first use.
  /// Set it to a subclass of [AppAmbitSdkFlutterPlatform] to replace it, for
  /// example in tests.
  static AppAmbitSdkFlutterPlatform get instance => _instance;

  static set instance(AppAmbitSdkFlutterPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Starts the native SDK with the [appKey] from the AppAmbit dashboard.
  ///
  /// Apps call `AppAmbitSdk.start` instead, which documents it in full.
  Future<void> startCore({required String appKey}) {
    throw UnimplementedError('startCore() not implemented');
  }

  /// Records a navigation breadcrumb called [name].
  Future<void> addBreadcrumb(String name) {
    throw UnimplementedError('addBreadcrumb() not implemented');
  }

  /// Associates later sessions, events and errors with [userId].
  ///
  /// Apps call `AppAmbitSdk.setUserId` instead, which documents it in full.
  Future<void> setUserId(String userId) {
    throw UnimplementedError('setUserId() not implemented');
  }

  /// Associates later sessions, events and errors with the user's [email].
  ///
  /// Apps call `AppAmbitSdk.setEmail` instead, which documents it in full.
  Future<void> setEmail(String email) {
    throw UnimplementedError('setEmail() not implemented');
  }

  /// Clears the SDK's current authentication token.
  ///
  /// Apps call `AppAmbitSdk.clearToken` instead, which documents it in full.
  Future<void> clearToken() {
    throw UnimplementedError('clearToken() not implemented');
  }

  /// Starts a session when manual session control is on.
  ///
  /// Apps call `AppAmbitSdk.startSession` instead, which documents it in full.
  Future<void> startSession() {
    throw UnimplementedError('startSession() not implemented');
  }

  /// Ends the current session when manual session control is on.
  ///
  /// Apps call `AppAmbitSdk.endSession` instead, which documents it in full.
  Future<void> endSession() {
    throw UnimplementedError('endSession() not implemented');
  }

  /// Turns off automatic session tracking, so sessions start and end only when
  /// requested.
  ///
  /// Apps call `AppAmbitSdk.enableManualSession` instead, which documents it in
  /// full.
  Future<void> enableManualSession() {
    throw UnimplementedError('enableManualSession() not implemented');
  }

  /// Tracks a custom event called [name] with its [properties].
  ///
  /// Apps call `AppAmbitSdk.trackEvent` instead, which documents it in full.
  Future<void> trackEvent(String name, Map<String, String> properties) {
    throw UnimplementedError('trackEvent() not implemented');
  }

  /// Sends a test event, to check that events reach the dashboard.
  ///
  /// Apps call `AppAmbitSdk.generateTestEvent` instead, which documents it in
  /// full.
  Future<void> generateTestEvent() {
    throw UnimplementedError('generateTestEvent() not implemented');
  }

  /// Whether the app crashed during the previous session.
  ///
  /// Apps call `AppAmbitSdk.didCrashInLastSession` instead, which documents it
  /// in full.
  Future<bool> didCrashInLastSession() {
    throw UnimplementedError('didCrashInLastSession() not implemented');
  }

  /// Crashes the app on purpose, to check crash reporting.
  ///
  /// Apps call `AppAmbitSdk.generateTestCrash` instead, which documents it in
  /// full.
  Future<void> generateTestCrash() {
    throw UnimplementedError('generateTestCrash() not implemented');
  }

  /// Sends an error built from an exception and its stack trace, described by
  /// [payload].
  ///
  /// Apps call `AppAmbitSdk.logError` instead, which documents it in full.
  Future<void> logError(Map<String, dynamic>? payload) {
    throw UnimplementedError('logError() not implemented');
  }

  /// Sends an error built from a message, described by [payload].
  ///
  /// Apps call `AppAmbitSdk.logError` instead, which documents it in full.
  Future<void> logErrorMessage(Map<String, dynamic> payload) {
    throw UnimplementedError('logErrorMessage() not implemented');
  }

  /// Turns on Remote Config.
  ///
  /// Apps call `AppAmbitSdk.enableConfig` instead, which documents it in full.
  Future<bool> enable() {
    throw UnimplementedError('enable() not implemented');
  }

  /// The Remote Config string value for [key].
  ///
  /// Apps call `AppAmbitSdk.getString` instead, which documents it in full.
  Future<String?> getString(String key) {
    throw UnimplementedError('getString() not implemented');
  }

  /// The Remote Config boolean value for [key].
  ///
  /// Apps call `AppAmbitSdk.getBoolean` instead, which documents it in full.
  Future<bool> getBoolean(String key) {
    throw UnimplementedError('getBoolean() not implemented');
  }

  /// The Remote Config integer value for [key].
  ///
  /// Apps call `AppAmbitSdk.getLong` instead, which documents it in full.
  Future<int> getLong(String key) {
    throw UnimplementedError('getLong() not implemented');
  }

  /// The Remote Config decimal value for [key].
  ///
  /// Apps call `AppAmbitSdk.getDouble` instead, which documents it in full.
  Future<double> getDouble(String key) {
    throw UnimplementedError('getDouble() not implemented');
  }

  /// Fetches the CMS entries of [contentType] that match [filters], with
  /// optional paging and ordering.
  ///
  /// Apps call `AppAmbitCms.content` instead, which documents it in full.
  Future<List<Map<String, dynamic>>> getCmsList({
    required String contentType,
    required List<Map<String, dynamic>> filters,
    int? page,
    int? perPage,
    String? orderBy,
    String? orderDir,
  }) {
    throw UnimplementedError('getCmsList() not implemented');
  }

  /// Runs one SQL statement, with `?` placeholders bound to [params].
  ///
  /// Apps call `AppAmbitDb.execute` instead, which documents it in full.
  Future<Map<dynamic, dynamic>> dbExecute(String sql, List<Object?>? params) {
    throw UnimplementedError('dbExecute() not implemented');
  }

  /// Runs several SQL [statements] in one round trip, inside a single
  /// transaction when [inTransaction] is true.
  ///
  /// Apps call `AppAmbitDb.batch` or `AppAmbitDb.batchInTransaction` instead,
  /// which documents it in full.
  Future<List<Map<dynamic, dynamic>>> dbBatch(
    List<Map<String, dynamic>> statements, {
    bool inTransaction = false,
  }) {
    throw UnimplementedError('dbBatch() not implemented');
  }

  /// Calls the Cloud Code [function] with the given HTTP [method], [query],
  /// [body] and [headers]. [correlationId] identifies the call so it can be
  /// cancelled.
  ///
  /// Apps call `CloudCode.call` instead, which documents it in full.
  Future<Map<dynamic, dynamic>> cloudCodeCall({
    required String correlationId,
    required String function,
    required String method,
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    throw UnimplementedError('cloudCodeCall() not implemented');
  }

  /// Cancels the pending Cloud Code call identified by [correlationId].
  ///
  /// Apps call `CloudCodeRequest.cancel` instead, which documents it in full.
  Future<void> cloudCodeCancel(String correlationId) {
    throw UnimplementedError('cloudCodeCancel() not implemented');
  }
}
