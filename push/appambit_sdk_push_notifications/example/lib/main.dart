import 'package:appambit_sdk_push_notifications/appambit_sdk_push_notifications.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Start the AppAmbit core SDK first (package appambit_sdk_flutter):
  // await AppAmbitSdk.start(appKey: '<YOUR-APPKEY>');

  await PushNotificationsSdk.start();
  await PushNotificationsSdk.requestNotificationPermission(
    callback: (granted) => debugPrint('Permission granted: $granted'),
  );

  // Called when a notification arrives while the app is open.
  PushNotificationsSdk.setForegroundListener((notification) {
    debugPrint('Received: ${notification.title}');
  });

  // Called when the user taps a notification.
  PushNotificationsSdk.setOpenedListener((notification) {
    debugPrint('Opened: ${notification.title}');
  });

  runApp(
    const MaterialApp(
      home: Scaffold(body: Center(child: Text('AppAmbit push example'))),
    ),
  );
}
