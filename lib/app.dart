import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/core/theme/app_theme.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_event.dart';
import 'package:vault_task_app/features/projects/presentation/pages/projects_page.dart';
import 'package:vault_task_app/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:vault_task_app/features/settings/presentation/pages/settings_page.dart';
import 'package:vault_task_app/features/stats/presentation/pages/stats_page.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:vault_task_app/features/tasks/presentation/pages/tasks_page.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_bloc.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_event.dart';
import 'package:vault_task_app/features/vault/presentation/pages/vault_page.dart';
import 'package:vault_task_app/features/vault/presentation/pages/vault_search_page.dart';
import 'package:vault_task_app/features/settings/presentation/bloc/notifications_cubit.dart';
import 'package:vault_task_app/core/notifications/notification_service.dart';
import 'package:vault_task_app/core/security/app_lock_service.dart';
import 'package:vault_task_app/features/settings/presentation/widgets/app_lock_gate.dart';

class VaultTaskApp extends StatelessWidget {
  const VaultTaskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<ThemeCubit>()),
        BlocProvider.value(value: sl<NotificationsCubit>()),
        BlocProvider(
          create: (_) => sl<TasksBloc>()
            ..add(const TasksSubscriptionRequested())
            ..add(const TasksDependenciesSubscriptionRequested()),
        ),
        BlocProvider(
          create: (_) =>
              sl<ProjectsBloc>()..add(const ProjectsSubscriptionRequested()),
        ),
        BlocProvider(
          create: (_) =>
              sl<VaultBloc>()..add(const VaultSubscriptionRequested()),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            builder: (context, child) => AppLockGate(
              lockService: sl<AppLockService>(),
              child: child ?? const SizedBox.shrink(),
            ),
            title: 'VaultTask',
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              FlutterQuillLocalizations.delegate,
            ],
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            home: const _MainShellPage(),
          );
        },
      ),
    );
  }
}

class _MainShellPage extends StatefulWidget {
  const _MainShellPage();

  @override
  State<_MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<_MainShellPage> {
  int _selectedIndex = 0;

  static const _titles = ['المهام', 'المشاريع', 'المقالات', 'الإحصائيات'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      sl<NotificationService>().requestPermissions();
    });
  }

  @override
  Widget build(BuildContext context) {
    const pages = [TasksPage(), ProjectsPage(), VaultPage(), StatsPage()];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          IconButton(
            tooltip: 'بحث',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const VaultSearchPage(),
                ),
              );
            },
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            tooltip: 'الإعدادات',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline_rounded),
            selectedIcon: Icon(Icons.check_circle_rounded),
            label: 'المهام',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: 'المشاريع',
          ),
          NavigationDestination(
            icon: Icon(Icons.article_outlined),
            selectedIcon: Icon(Icons.article_rounded),
            label: 'المقالات',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'الإحصائيات',
          ),
        ],
      ),
    );
  }
}
