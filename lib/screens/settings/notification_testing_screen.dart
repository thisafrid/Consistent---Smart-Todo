import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/models.dart';
import '../../services/notifications/notification_service.dart';
import '../../services/notifications/quiet_hours_service.dart';
import '../../providers/settings_provider.dart';
import 'dart:async';

class NotificationTestingScreen extends ConsumerStatefulWidget {
  const NotificationTestingScreen({super.key});

  @override
  ConsumerState<NotificationTestingScreen> createState() => _NotificationTestingScreenState();
}

class _NotificationTestingScreenState extends ConsumerState<NotificationTestingScreen> {
  String _lastAction = 'None';
  int _pendingCount = 0;
  bool _hasPermission = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
    // Auto-refresh status every 5 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) => _refreshStatus());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    final permissions = await NotificationService.instance.arePermissionsGranted();
    final count = await NotificationService.instance.getPendingNotificationsCount();
    if (mounted) {
      setState(() {
        _hasPermission = permissions;
        _pendingCount = count;
      });
    }
  }

  Future<void> _sendTestNotification(TaskPriority priority, {bool isSticky = false}) async {
    final now = DateTime.now();

    // We use ignoreOffset: true in the service, so we just set the exact time we want the notification to appear.
    final dueFuture = now.add(const Duration(seconds: 5));

    final task = Task(
      id: 'test_${now.millisecondsSinceEpoch}',
      title: 'Test ${priority.name} Notification',
      description: 'This is a test notification generated at ${now.hour}:${now.minute}',
      dueDate: dueFuture, 
      dueTime: TimeOfDay.fromDateTime(dueFuture),
      priority: priority,
      createdAt: now,
      projectId: 'inbox',
    );

    setState(() => _lastAction = 'Scheduling ${priority.name}...');
    
    // Use ignoreOffset to ensure it fires exactly at dueFuture (now + 5s)
    await NotificationService.instance.scheduleTaskNotification(task, ignoreOffset: true);
    
    setState(() => _lastAction = 'Scheduled for +5s');
    _refreshStatus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Testing'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildStatusCard(),
          const SizedBox(height: 16),
          _buildTestSection(),
          const SizedBox(height: 16),
          _buildQuietHoursStatus(),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('System Status', style: Theme.of(context).textTheme.titleMedium),
            const Divider(),
            _StatusRow(
              label: 'Permissions', 
              value: _hasPermission ? 'Granted' : 'Denied',
              isError: !_hasPermission,
            ),
            _StatusRow(
              label: 'Pending Notifications', 
              value: _pendingCount.toString(),
            ),
            _StatusRow(
              label: 'Last Action', 
              value: _lastAction,
            ),
            const SizedBox(height: 8),
            if (!_hasPermission)
              FilledButton(
                onPressed: () async {
                  await NotificationService.instance.requestPermissions();
                  _refreshStatus();
                },
                child: const Text('Request Permissions'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Send Test Notifications', style: Theme.of(context).textTheme.titleMedium),
            const Text('Notifications scheduled for 5 seconds from now', style: TextStyle(fontSize: 12, color: Colors.grey)),
            const Divider(),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Urgent (Sticky)'),
                  avatar: const Icon(Icons.priority_high, color: Colors.red, size: 16),
                  onPressed: () => _sendTestNotification(TaskPriority.urgent, isSticky: true),
                ),
                ActionChip(
                  label: const Text('High Priority'),
                  avatar: const Icon(Icons.arrow_upward, color: Colors.orange, size: 16),
                  onPressed: () => _sendTestNotification(TaskPriority.high),
                ),
                ActionChip(
                  label: const Text('Medium Priority'),
                  avatar: const Icon(Icons.remove, color: Colors.blue, size: 16),
                  onPressed: () => _sendTestNotification(TaskPriority.medium),
                ),
                ActionChip(
                  label: const Text('Low Priority'),
                  avatar: const Icon(Icons.arrow_downward, color: Colors.grey, size: 16),
                  onPressed: () => _sendTestNotification(TaskPriority.low),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuietHoursStatus() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quiet Hours Logic', style: Theme.of(context).textTheme.titleMedium),
            const Divider(),
            Text('Current Status: ${QuietHoursService.instance.getQuietHoursStatus()}'),
            FutureBuilder<bool>(
              future: Future.value(QuietHoursService.instance.isQuietTime()), 
              builder: (context, snapshot) {
                final isQuiet = snapshot.data ?? false;
                return Text(
                  'Is Quiet Time Now: ${isQuiet ? "YES" : "NO"}',
                  style: TextStyle(
                    color: isQuiet ? Colors.orange : Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                );
              }
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isError;

  const _StatusRow({required this.label, required this.value, this.isError = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isError ? Colors.red : null,
            ),
          ),
        ],
      ),
    );
  }
}
