import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/settings.dart';
import '../models/task.dart';

class SettingsService {
  static const String _boxName = 'app_settings';
  static const String _key = 'current_settings';

  Box<SettingsModel>? _box;

  // Singleton pattern
  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;
  SettingsService._internal();

  SettingsModel _currentSettings = const SettingsModel();

  Future<void> init() async {
    if (!Hive.isAdapterRegistered(11)) {
      Hive.registerAdapter(SettingsModelAdapter());
    }

    try {
      _box = await Hive.openBox<SettingsModel>(_boxName);
    } catch (e) {
      // Box data is corrupted (migration issues), delete and recreate
      debugPrint('Settings box corrupted during open, deleting: $e');
      await Hive.deleteBoxFromDisk(_boxName);
      _box = await Hive.openBox<SettingsModel>(_boxName);
    }
    
    try {
      // Load existing settings or save defaults if empty
      if (_box!.containsKey(_key)) {
        _currentSettings = _box!.get(_key)!;
      } else {
        _currentSettings = const SettingsModel();
        await _box!.put(_key, _currentSettings);
      }
    } catch (e) {
      // Handle corrupted box data (migration issues)
      debugPrint('Settings data corrupted, resetting to defaults: $e');
      await _box!.clear();
      _currentSettings = const SettingsModel();
      await _box!.put(_key, _currentSettings);
      debugPrint('Settings reset to defaults successfully');
    }
  }

  SettingsModel get settings => _currentSettings;

  Future<void> saveSettings(SettingsModel newSettings) async {
    _currentSettings = newSettings;
    await _box!.put(_key, newSettings);
  }

  Future<void> updateSetting<T>({
    required SettingsModel Function(SettingsModel, T) updater,
    required T value,
  }) async {
    final newSettings = updater(_currentSettings, value);
    await saveSettings(newSettings);
  }

  // --- Data Export/Import ---

  Future<bool> exportTasks() async {
    try {
      final taskBox = Hive.box<Task>('tasks');
      final tasks = taskBox.values.toList();
      
      // Convert tasks to JSON using the Task.toJson() method
      final List<Map<String, dynamic>> jsonList = tasks.map((task) => task.toJson()).toList();

      final jsonString = jsonEncode(jsonList);
      final validFilename = 'todo_backup_${DateTime.now().millisecondsSinceEpoch}.json';
      
      // Save to temp file
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/$validFilename');
      await file.writeAsString(jsonString);

      // Share the file
      final result = await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], text: 'My Todo Backup'),
      );
      return result.status == ShareResultStatus.success;

    } catch (e) {
      debugPrint('Export failed: $e');
      return false;
    }
  }

  Future<bool> importTasks() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null) {
        File file = File(result.files.single.path!);
        String jsonString = await file.readAsString();
        List<dynamic> jsonList = jsonDecode(jsonString);

        final taskBox = Hive.box<Task>('tasks');
        
        int importedCount = 0;
        for (var item in jsonList) {
          try {
            // Use Task.fromJson to reconstruct the task
            final task = Task.fromJson(item as Map<String, dynamic>);
            await taskBox.put(task.id, task);
            importedCount++;
          } catch (e) {
            debugPrint('Failed to import task: $e');
            // Continue with next task
          }
        }
        
        debugPrint('Successfully imported $importedCount tasks');
        return importedCount > 0;
      }
      return false;
    } catch (e) {
      debugPrint('Import failed: $e');
      return false;
    }
  }
  
  Future<void> clearAllTasks() async {
     final taskBox = Hive.box<Task>('tasks');
     await taskBox.clear();
  }

  Future<void> clearCompletedTasks() async {
    final taskBox = Hive.box<Task>('tasks');
    final keysToDelete = taskBox.values
        .where((task) => task.isCompleted)
        .map((task) => task.id)
        .toList();
    await taskBox.deleteAll(keysToDelete);
  }

  Future<String> getDatabaseSize() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      // Hive boxes are usually stored in app documents or a subdirectory
      // Simple approximation: check Hive box file sizes if possible, or just the hive dir
      // Since we don't know exact path Hive uses internally without more logic,
      // we'll estimate based on standard Hive behavior or just return a placeholder logic
      // if specific file access is tricky.
      // Better approach:
      int totalBytes = 0;
      if (await appDir.exists()) {
         // This is a rough estimate, might include other things. 
         // For accuracy, we'd need Hive.path check if available (it is in path_provider usually)
         // Let's iterate likely files.
         await for (var file in appDir.list(recursive: true, followLinks: false)) {
           if (file is File && file.path.endsWith('.hive')) {
             totalBytes += await file.length();
           }
         }
      }
      
      final mb = totalBytes / (1024 * 1024);
      return '${mb.toStringAsFixed(2)} MB';
    } catch (e) {
      return 'Unknown';
    }
  }

  Future<void> resetSettings() async {
    await saveSettings(const SettingsModel());
  }
}
