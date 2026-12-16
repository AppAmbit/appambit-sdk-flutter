/// The platform interface behind the AppAmbit push notifications SDK.
///
/// Apps use `PushNotificationsSdk` from
/// `package:appambit_sdk_push_notifications/appambit_sdk_push_notifications.dart`
/// instead. This library is public so that tests can replace
/// [AppambitSdkPushNotificationsPlatform.instance] with a fake.
library;

import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'appambit_sdk_push_notifications_method_channel.dart';
import 'src/push_notification_data.dart';

/// A function called with a received or tapped notification.
typedef PushNotificationListener = void Function(PushNotificationData data);

/// A function called with whether notification permission was granted.
typedef PermissionResultCallback = void Function(bool granted);

/// The interface each platform implementation of the push SDK provides.
///
/// Each method mirrors a `PushNotificationsSdk` call and throws
/// [UnimplementedError] until an implementation overrides it. Extend this
/// class (do not implement it) to create a fake for tests.
abstract class AppambitSdkPushNotificationsPlatform extends PlatformInterface {
  /// Creates an implementation. Subclasses must call this constructor.
  AppambitSdkPushNotificationsPlatform() : super(token: _token);

  static final Object _token = Object();

  static AppambitSdkPushNotificationsPlatform _instance =
      MethodChannelAppambitSdkPushNotifications();

  /// The implementation in use. Defaults to
  /// [MethodChannelAppambitSdkPushNotifications].
  ///
  /// Set it to a subclass of [AppambitSdkPushNotificationsPlatform] to
  /// replace it, for example in tests.
  static AppambitSdkPushNotificationsPlatform get instance => _instance;

  static set instance(AppambitSdkPushNotificationsPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Starts the push notifications module, registers the device with FCM
  /// (Android) or APNs (iOS) and uploads the token to AppAmbit.
  ///
  /// Apps call `PushNotificationsSdk.start` instead, which documents it in
  /// full.
  Future<void> start() {
    throw UnimplementedError('start() has not been implemented.');
  }

  /// Asks the user for permission to show notifications and calls [callback]
  /// with the result.
  ///
  /// Apps call `PushNotificationsSdk.requestNotificationPermission` instead,
  /// which documents it in full.
  Future<void> requestNotificationPermission({
    PermissionResultCallback? callback,
  }) {
    throw UnimplementedError(
      'requestNotificationPermission() has not been implemented.',
    );
  }

  /// Whether the user has allowed notifications for this app in the system
  /// settings.
  ///
  /// Apps call `PushNotificationsSdk.hasNotificationPermission` instead, which
  /// documents it in full.
  Future<bool> hasNotificationPermission() {
    throw UnimplementedError(
      'hasNotificationPermission() has not been implemented.',
    );
  }

  /// Turns push delivery on or off at the SDK level, independently of the
  /// system permission.
  ///
  /// Apps call `PushNotificationsSdk.setNotificationsEnabled` instead, which
  /// documents it in full.
  Future<void> setNotificationsEnabled(bool enabled) {
    throw UnimplementedError(
      'setNotificationsEnabled() has not been implemented.',
    );
  }

  /// Whether push delivery is turned on at the SDK level.
  ///
  /// Apps call `PushNotificationsSdk.isNotificationsEnabled` instead, which
  /// documents it in full.
  Future<bool> isNotificationsEnabled() {
    throw UnimplementedError(
      'isNotificationsEnabled() has not been implemented.',
    );
  }

  /// Sets the [listener] called when a notification arrives while the app is in
  /// the foreground. Replaces any previous listener.
  ///
  /// Apps call `PushNotificationsSdk.setForegroundListener` instead, which
  /// documents it in full.
  void setForegroundListener(PushNotificationListener listener) {
    throw UnimplementedError(
      'setForegroundListener() has not been implemented.',
    );
  }

  /// Sets the [listener] called when the user taps a notification. Replaces any
  /// previous listener.
  ///
  /// Apps call `PushNotificationsSdk.setOpenedListener` instead, which
  /// documents it in full.
  void setOpenedListener(PushNotificationListener listener) {
    throw UnimplementedError('setOpenedListener() has not been implemented.');
  }

  /// Android only. Sets the [listener] called in a background isolate when a
  /// notification arrives while the app is in the background or closed.
  ///
  /// Apps call `PushNotificationsSdk.Android.setBackgroundHandler` instead,
  /// which documents it in full.
  Future<void> setBackgroundHandler(PushNotificationListener listener) {
    throw UnimplementedError(
      'setBackgroundHandler() has not been implemented.',
    );
  }
}
