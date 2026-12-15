import 'package:appambit_sdk_flutter/appambit_sdk_flutter.dart';
import 'package:appambit_sdk_push_notifications/appambit_sdk_push_notifications.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The AppAmbit core SDK must be started before the push module.
  await AppAmbitSdk.start(appKey: '<YOUR-APPKEY>');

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

  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('AppAmbit push example'))),
    );
  }
}
