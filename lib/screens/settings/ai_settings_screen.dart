import 'package:flutter/material.dart';

import '../../services/nlp/gemini_api_key_service.dart';
import '../../services/nlp/gemini_nlp_service.dart';

/// Screen for configuring AI-powered NLP settings
class AISettingsScreen extends StatefulWidget {
  const AISettingsScreen({super.key});

  @override
  State<AISettingsScreen> createState() => _AISettingsScreenState();
}

class _AISettingsScreenState extends State<AISettingsScreen> {
  final _apiKeyController = TextEditingController();
  final _geminiService = GeminiNLPService();
  final _apiKeyService = GeminiApiKeyService();

  bool _isLoading = true;
  bool _hasApiKey = false;
  String _maskedApiKey = '';
  bool _isTestingConnection = false;
  bool? _connectionTestResult;

  @override
  void initState() {
    super.initState();
    _loadApiKey();
  }

  Future<void> _loadApiKey() async {
    setState(() => _isLoading = true);
    
    _hasApiKey = await _apiKeyService.hasApiKey();
    if (_hasApiKey) {
      _maskedApiKey = await _apiKeyService.getMaskedApiKey();
      final key = await _apiKeyService.getApiKey();
      if (key != null) {
        await _geminiService.initialize(key);
      }
    }
    
    setState(() => _isLoading = false);
  }

  Future<void> _saveApiKey() async {
    final key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an API key')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _apiKeyService.saveApiKey(key);
      await _geminiService.initialize(key);
      _apiKeyController.clear();
      await _loadApiKey();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('API key saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save API key: $e')),
        );
      }
    }

    setState(() => _isLoading = false);
  }

  Future<void> _deleteApiKey() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete API Key?'),
        content: const Text(
          'This will disable AI-powered task parsing. You can add a new key anytime.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _apiKeyService.deleteApiKey();
      _geminiService.dispose();
      await _loadApiKey();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('API key deleted')),
        );
      }
    }
  }

  Future<void> _testConnection() async {
    setState(() {
      _isTestingConnection = true;
      _connectionTestResult = null;
    });

    try {
      final success = await _geminiService.testConnection();
      setState(() => _connectionTestResult = success);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? '✓ Connection successful! AI parsing is ready.'
                  : '✗ Connection failed. Check your API key.',
            ),
            backgroundColor: success ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() => _connectionTestResult = false);
    }

    setState(() => _isTestingConnection = false);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Settings'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Info Card
                Card(
                  color: colorScheme.primaryContainer.withAlpha(50),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          color: colorScheme.primary,
                          size: 32,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AI-Powered Parsing',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Understand complex natural language inputs like "call mom end of week" or "urgent meeting about project"',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // API Key Section
                Text(
                  'Gemini API Key',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Get your free API key from Google AI Studio',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 16),

                if (_hasApiKey) ...[
                  // Show saved API key
                  Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.key,
                        color: colorScheme.primary,
                      ),
                      title: const Text('API Key'),
                      subtitle: Text(_maskedApiKey),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isTestingConnection)
                            const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            IconButton(
                              icon: Icon(
                                _connectionTestResult == true
                                    ? Icons.check_circle
                                    : _connectionTestResult == false
                                        ? Icons.error
                                        : Icons.sync,
                                color: _connectionTestResult == true
                                    ? Colors.green
                                    : _connectionTestResult == false
                                        ? Colors.red
                                        : null,
                              ),
                              tooltip: 'Test Connection',
                              onPressed: _testConnection,
                            ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Delete API Key',
                            onPressed: _deleteApiKey,
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  // API Key Input
                  TextField(
                    controller: _apiKeyController,
                    decoration: InputDecoration(
                      labelText: 'API Key',
                      hintText: 'AIza...',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.key),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.save),
                        onPressed: _saveApiKey,
                      ),
                    ),
                    obscureText: true,
                    onSubmitted: (_) => _saveApiKey(),
                  ),
                ],

                const SizedBox(height: 32),

                // How to get API key
                ExpansionTile(
                  leading: Icon(
                    Icons.help_outline,
                    color: colorScheme.primary,
                  ),
                  title: const Text('How to get an API key'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildStep(1, 'Visit Google AI Studio',
                              'Go to aistudio.google.com'),
                          _buildStep(2, 'Sign in with Google',
                              'Use your Google account'),
                          _buildStep(3, 'Create API Key',
                              'Click "Get API Key" → "Create API Key"'),
                          _buildStep(
                              4, 'Copy & paste here', 'Your key starts with "AIza"'),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Benefits
                ExpansionTile(
                  leading: Icon(
                    Icons.star_outline,
                    color: colorScheme.primary,
                  ),
                  title: const Text('What AI parsing can do'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _buildBenefit(
                            Icons.calendar_today,
                            'Natural Dates',
                            '"end of week" → Friday',
                          ),
                          _buildBenefit(
                            Icons.priority_high,
                            'Inferred Priority',
                            '"urgent meeting" → High priority',
                          ),
                          _buildBenefit(
                            Icons.timer,
                            'Smart Duration',
                            '"takes about an hour" → 60min',
                          ),
                          _buildBenefit(
                            Icons.repeat,
                            'Complex Recurrence',
                            '"every weekday except Friday"',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildStep(int number, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            child: Text(
              '$number',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefit(IconData icon, String title, String example) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  example,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
