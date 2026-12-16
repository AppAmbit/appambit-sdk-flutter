// A minimal app showing the main AppAmbit SDK features.
//
// For a complete app covering every feature, see `appambit_test_app` in the
// repository: https://github.com/AppAmbit/appambit-sdk-flutter

import 'package:appambit_sdk_flutter/appambit_sdk_flutter.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Optional: turn on Remote Config before starting the SDK.
  await AppAmbitSdk.enableConfig();

  // Start the SDK with the app key from the AppAmbit dashboard. Uncaught
  // errors are reported automatically from here on.
  await AppAmbitSdk.start(appKey: '<YOUR-APPKEY>');

  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AppAmbit example',
      // Records screen changes as breadcrumbs shown next to errors.
      navigatorObservers: [AppAmbitSdk()],
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _output = '';

  void _show(Object? value) => setState(() => _output = '$value');

  // Analytics: track a custom event with properties.
  Future<void> _trackEvent() async {
    await AppAmbitSdk.trackEvent('button_clicked', {'screen': 'home'});
    _show('Event sent');
  }

  // Errors: log a handled exception with its stack trace.
  Future<void> _logError() async {
    try {
      throw StateError('Something went wrong');
    } catch (e, st) {
      await AppAmbitSdk.logError(
        exception: e,
        stackTrace: st,
        properties: {'screen': 'home'},
      );
      _show('Error logged');
    }
  }

  // Remote Config: read a value set in the dashboard.
  Future<void> _readConfig() async {
    _show(await AppAmbitSdk.getString('welcome_message'));
  }

  // Database: query the cloud database linked to the app.
  Future<void> _queryDb() async {
    try {
      final users = await AppAmbitDb.from(
        'users',
      ).select(['id', 'name']).orderBy('name').limit(10).get();
      _show(users);
    } on StateError catch (e) {
      _show(e.message);
    }
  }

  // CMS: read entries of a content type.
  Future<void> _readCms() async {
    final articles = await AppAmbitCms.content(
      'articles',
      fromJson: (json) => json['title'] as String?,
    ).orderByDescending('created_at').getPerPage(5).getList();
    _show(articles);
  }

  // Cloud Code: call an HTTP function by its slug.
  Future<void> _callFunction() async {
    try {
      final response = await CloudCode.call(
        'hello',
        body: {'name': 'Flutter'},
        timeout: const Duration(seconds: 10),
      ).future;
      _show('HTTP ${response.statusCode}: ${response.data}');
    } on CloudCodeError catch (e) {
      _show('${e.code.name}: ${e.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = <String, Future<void> Function()>{
      'Track event': _trackEvent,
      'Log error': _logError,
      'Read Remote Config': _readConfig,
      'Query database': _queryDb,
      'Read CMS': _readCms,
      'Call Cloud Code': _callFunction,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('AppAmbit example')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final entry in actions.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton(
                onPressed: entry.value,
                child: Text(entry.key),
              ),
            ),
          const SizedBox(height: 16),
          SelectableText(_output),
        ],
      ),
    );
  }
}
