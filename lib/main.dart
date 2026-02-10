import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'models/task.dart';
import 'models/project.dart';
import 'models/subtask.dart';
import 'models/task_filter.dart';
import 'models/recurring_pattern.dart';
import 'models/time_of_day_adapter.dart';
import 'models/duration_adapter.dart';
import 'screens/home/home_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'services/database/task_database_service.dart';
import 'services/database/project_database_service.dart';
import 'services/database/subtask_database_service.dart';
import 'services/database/sqlite/sqlite_database.dart';
import 'services/database/migration/hive_to_sqlite_migrator.dart';
import 'services/notifications/notification_service.dart';
import 'services/onboarding_service.dart';

import 'services/settings_service.dart';
import 'providers/settings_provider.dart';
import 'utils/smooth_page_route.dart';

// Global navigator key for notification handling
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();

  // Register TypeAdapters for all models
  Hive.registerAdapter(TaskAdapter());
  Hive.registerAdapter(ProjectAdapter());
  Hive.registerAdapter(SubtaskAdapter());
  Hive.registerAdapter(TaskPriorityAdapter());
  Hive.registerAdapter(TaskStatusAdapter());
  Hive.registerAdapter(RecurringPatternAdapter());
  Hive.registerAdapter(RecurrenceTypeAdapter());
  Hive.registerAdapter(WeekdayAdapter());
  Hive.registerAdapter(RecurrenceEndConditionAdapter());
  Hive.registerAdapter(TimeOfDayAdapter()); // Register TimeOfDay adapter
  Hive.registerAdapter(DurationAdapter());
  
  // Filter Adapters
  Hive.registerAdapter(TaskFilterAdapter());
  Hive.registerAdapter(TimeFilterAdapter());
  Hive.registerAdapter(SortOptionAdapter());

  // Initialize Settings Service (Registers SettingsModelAdapter and opens box)
  try {
    await SettingsService().init();
  } catch (e) {
    debugPrint('Failed to initialize settings: $e');
  }

  // Initialize SQLite database and run migration from Hive
  try {
    await SQLiteDatabase.instance.database;
    debugPrint('[SQLiteDatabase] Database initialized');
    
    // Run Hive to SQLite migration (one-time on first launch)
    await HiveToSqliteMigrator.instance.migrateIfNeeded();
  } catch (e) {
    debugPrint('Failed to initialize SQLite database: $e');
    // Continue anyway - will use Hive as fallback
  }

  // Initialize Hive database services (kept for migration and settings)
  try {
    await TaskDatabaseService.instance.initialize();
    await SubtaskDatabaseService.instance.initialize();
    await ProjectDatabaseService().initDefaultProjects();
  } catch (e) {
    debugPrint('Failed to initialize Hive database: $e');
    // Continue anyway - error will be shown in UI
  }

  // Open search history box
  try {
    await Hive.openBox<String>('search_history');
  } catch (e) {
    debugPrint('Failed to open search history box: $e');
  }

  // Initialize onboarding service
  try {
    await OnboardingService().init();
  } catch (e) {
    debugPrint('Failed to initialize onboarding: $e');
  }

  // Initialize notification service
  try {
    await NotificationService.instance.initialize();
  } catch (e) {
    debugPrint('Failed to initialize notifications: $e');
    // Continue anyway - notifications won't work but app is functional
  }

  runApp(
    const ProviderScope(
      child: ConsistentApp(),
    ),
  );
}

class ConsistentApp extends ConsumerWidget {
  const ConsistentApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Set navigator key for notification service
    NotificationService.navigatorKey = navigatorKey;

    final themeMode = ref.watch(themeModeProvider);
    
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Consistent',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'SF Pro Display',
        popupMenuTheme: PopupMenuThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 4,
          surfaceTintColor: Colors.transparent,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'SF Pro Display',
        popupMenuTheme: PopupMenuThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 4,
          surfaceTintColor: Colors.transparent,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      themeMode: themeMode,
      home: const AppInitializer(),
    );
  }
}

/// Widget to check onboarding status and route accordingly
class AppInitializer extends StatelessWidget {
  const AppInitializer({super.key});

  @override
  Widget build(BuildContext context) {
    final onboardingService = OnboardingService();
    final isOnboardingCompleted = onboardingService.isOnboardingCompleted();

    if (isOnboardingCompleted) {
      return const HomeScreen();
    } else {
      return OnboardingScreen(
        onComplete: () {
          // Navigate to home screen after onboarding
          Navigator.of(context).pushReplacement(
            FadePageRoute(
              page: const HomeScreen(),
            ),
          );
        },
      );
    }
  }
}
