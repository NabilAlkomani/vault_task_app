import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/core/theme/app_theme.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_event.dart';
import 'package:vault_task_app/features/projects/presentation/pages/projects_page.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:vault_task_app/features/tasks/presentation/pages/tasks_page.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_bloc.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_event.dart';
import 'package:vault_task_app/features/vault/presentation/pages/vault_page.dart';
import 'package:vault_task_app/features/vault/presentation/pages/vault_search_page.dart';

class VaultTaskApp extends StatelessWidget {
  const VaultTaskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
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
      child: MaterialApp(
        title: 'VaultTask',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: const [FlutterQuillLocalizations.delegate],
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const _MainShellPage(),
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

  static const _titles = [
    'مهام اليوم',
    'المشاريع',
    'الخزنة والمقالات',
    'النسخ الاحتياطي',
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      const TasksPage(),
      const ProjectsPage(),
      const VaultPage(),
      const _PlaceholderTab(
        icon: Icons.cloud_done_rounded,
        title: 'النسخ الاحتياطي المشفر على Google Drive',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          IconButton(
            tooltip: 'البحث الفوري (FTS5)',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const VaultSearchPage(),
                ),
              );
            },
            icon: const Icon(Icons.search_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Tooltip(
              message: 'التخزين المحلي مشفر بـ ChaCha20 و AES-256-GCM',
              child: Icon(
                Icons.verified_user_rounded,
                size: 20,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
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
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: 'اليوم',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: 'المشاريع',
          ),
          NavigationDestination(
            icon: Icon(Icons.article_outlined),
            selectedIcon: Icon(Icons.article_rounded),
            label: 'الخزنة',
          ),
          NavigationDestination(
            icon: Icon(Icons.cloud_done_outlined),
            selectedIcon: Icon(Icons.cloud_done_rounded),
            label: 'النسخ',
          ),
        ],
      ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  final IconData icon;
  final String title;

  const _PlaceholderTab({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: const Color(0xFF64748B)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Color(0xFF94A3B8))),
        ],
      ),
    );
  }
}
