import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../services/notifications/notification_channels.dart';

class NotificationChannelsScreen extends ConsumerWidget {
  const NotificationChannelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Channels'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Customize sound, vibration, and behavior for each priority level. '
                'On Android, these settings are managed in system settings.',
                style: TextStyle(height: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _ChannelTile(
            title: 'Urgent Tasks',
            subtitle: 'Cannot-miss sticky notifications',
            color: Colors.red,
            channelId: NotificationChannels.urgentChannel.id,
          ),
          _ChannelTile(
            title: 'High Priority',
            subtitle: 'Important task reminders',
            color: Colors.orange,
            channelId: NotificationChannels.highPriorityChannel.id,
          ),
          _ChannelTile(
            title: 'Regular Tasks',
            subtitle: 'Standard reminders',
            color: Colors.blue,
            channelId: NotificationChannels.regularChannel.id,
          ),
        ],
      ),
    );
  }
}

class _ChannelTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color color;
  final String channelId;

  const _ChannelTile({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.channelId,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.2),
          child: Icon(Icons.notifications_active, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.settings_outlined),
        onTap: () async {
          // Open generic notification settings because opening specific channel 
          // often fails or varies too much by vendor.
          // Or strictly: openAppSettings() opens app details.
          await openAppSettings(); 
        },
      ),
    );
  }
}
