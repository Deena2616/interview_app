import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

void main() {
  runApp(const ReminderApp());
}

class ReminderApp extends StatelessWidget {
  const ReminderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reminder Notifications',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.teal,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}


class ReminderType {
  final int id;
  final String key;
  final String title;
  final String body;
  final IconData icon;
  bool enabled;

  ReminderType({
    required this.id,
    required this.key,
    required this.title,
    required this.body,
    required this.icon,
    this.enabled = false,
  });
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _channel = MethodChannel('reminder_app/alarms');

  
  int _intervalSeconds = 30;

  bool _exactAlarmGranted = false;

  final List<ReminderType> _reminders = [
    ReminderType(
      id: 1,
      key: 'water',
      title: 'Drink Water 💧',
      body: 'Time to drink a glass of water!',
      icon: Icons.local_drink,
    ),
    ReminderType(
      id: 2,
      key: 'tablet',
      title: 'Tablet Time 💊',
      body: "Don't forget to take your tablet/medicine.",
      icon: Icons.medication,
    ),
    ReminderType(
      id: 3,
      key: 'lunch',
      title: 'Lunch Time 🍱',
      body: 'It is time to have your lunch.',
      icon: Icons.lunch_dining,
    ),
    ReminderType(
      id: 4,
      key: 'work',
      title: 'Work Time 💻',
      body: 'Back to work! Stay focused.',
      icon: Icons.work,
    ),
    ReminderType(
      id: 5,
      key: 'home',
      title: 'Home Time 🏠',
      body: 'Time to head home.',
      icon: Icons.home,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('requestNotificationPermission');
      final granted =
          await _channel.invokeMethod<bool>('checkExactAlarmPermission');
      setState(() => _exactAlarmGranted = granted ?? false);
    } on PlatformException catch (e) {
      debugPrint('Permission check failed: ${e.message}');
    }
  }

  Future<void> _requestExactAlarmPermission() async {
    if (kIsWeb) {
      debugPrint('Web: exact alarm permission not available');
      return;
    }
    try {
      await _channel.invokeMethod('requestExactAlarmPermission');
    } on PlatformException catch (e) {
      debugPrint('Failed to open settings: ${e.message}');
    }
  }

  Future<void> _toggleReminder(ReminderType r, bool value) async {
    setState(() => r.enabled = value);
    try {
      if (kIsWeb) {
        debugPrint('Web: skipping native reminder ${r.key}');
        return;
      }
      if (value) {
        await _channel.invokeMethod('startReminder', {
          'id': r.id,
          'title': r.title,
          'body': r.body,
          'intervalSeconds': _intervalSeconds,
        });
      } else {
        await _channel.invokeMethod('stopReminder', {'id': r.id});
      }
    } on PlatformException catch (e) {
      debugPrint('Toggle failed: ${e.message}');
    }
  }

  Future<void> _startAll() async {
    for (final r in _reminders) {
      if (!r.enabled) {
        await _toggleReminder(r, true);
      }
    }
  }

  Future<void> _stopAll() async {
    for (final r in _reminders) {
      if (r.enabled) {
        await _toggleReminder(r, false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminder Notifications'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!_exactAlarmGranted) _buildPermissionBanner(),
          _buildIntervalCard(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _startAll,
                  icon: const Icon(Icons.notifications_active),
                  label: const Text('Start All'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _stopAll,
                  icon: const Icon(Icons.notifications_off),
                  label: const Text('Stop All'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ..._reminders.map(_buildReminderTile),
          const SizedBox(height: 24),
          const Text(
            'Notifications keep firing even if the app is closed or the '
            'phone is idle, as long as the app has not been force-stopped '
            'and battery optimisation is disabled for it (see README).',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionBanner() {
    return Card(
      color: Colors.amber.shade100,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'For true 30-second precision, grant the "Alarms & '
              'reminders" permission. Without it, Android forces a minimum '
              '~60 second interval.',
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _requestExactAlarmPermission,
              child: const Text('Grant Permission'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntervalCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.timer),
            const SizedBox(width: 12),
            const Text('Repeat every'),
            Expanded(
              child: Slider(
                value: _intervalSeconds.toDouble(),
                min: 30,
                max: 300,
                divisions: 27,
                label: '$_intervalSeconds s',
                onChanged: (v) =>
                    setState(() => _intervalSeconds = v.round()),
              ),
            ),
            Text('${_intervalSeconds}s'),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderTile(ReminderType r) {
    return Card(
      child: SwitchListTile(
        secondary: Icon(r.icon),
        title: Text(r.title),
        subtitle: Text(r.body),
        value: r.enabled,
        onChanged: (v) => _toggleReminder(r, v),
      ),
    );
  }
}
