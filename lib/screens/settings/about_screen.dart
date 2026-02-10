import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../widgets/settings_section.dart';
import '../../widgets/settings_tile.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  String _version = '...';
  String _buildNumber = '';

  @override
  void initState() {
    super.initState();
    _loadAppInfo();
  }

  Future<void> _loadAppInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _version = info.version;
        _buildNumber = info.buildNumber;
      });
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch $url')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 32),
          Center(
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Consistent Web',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  'Version $_version ($_buildNumber)',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          SettingsSection(
            children: [
              SettingsTile(
                leading: Icons.person_outline,
                title: 'Developer',
                subtitle: 'Mohammad Afrid',
                // trailing: const SizedBox(), // No persistent trailing icon
                showDivider: true,
              ),
              SettingsTile(
                leading: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                onTap: () => _launchUrl('https://example.com/privacy'),
              ),
              SettingsTile(
                leading: Icons.description_outlined,
                title: 'Terms of Service',
                onTap: () => _launchUrl('https://example.com/terms'),
              ),
              SettingsTile(
                leading: Icons.star_rate_rounded,
                title: 'Rate App',
                onTap: () => _launchUrl('market://details?id=com.example.todo'), // Replace with actual package
              ),
              SettingsTile(
                leading: Icons.share_rounded,
                title: 'Share App',
                onTap: () {
                  SharePlus.instance.share(
                    ShareParams(
                      text: 'Check out Consistent - the best todo app for staying organized! 📝✨\n\nhttps://play.google.com/store/apps/details?id=com.example.todo',
                      title: 'Consistent Todo App',
                    ),
                  );
                },
              ),
              SettingsTile(
                leading: Icons.feedback_outlined,
                title: 'Send Feedback',
                onTap: () => _launchUrl('mailto:afrid@example.com?subject=Consistent%20App%20Feedback'),
                showDivider: false,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Made with ❤️ in Flutter',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
