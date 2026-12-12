import 'package:flutter/material.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/core/theme/app_theme.dart';

class VaultTaskApp extends StatelessWidget {
  const VaultTaskApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VaultTask',
      debugShowCheckedModeBanner: false,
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

  static const _titles = ['مهام اليوم', 'المشاريع', 'الخزنة والمقالات', 'النسخ الاحتياطي'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<String?>(
          future: sl<AppDatabase>().getCipherVersion(),
          builder: (context, snapshot) {
            final cipherVersion = snapshot.data;
            final isEncrypted = cipherVersion != null && cipherVersion.isNotEmpty;

            return Card(
              child: ListTile(
                leading: Icon(
                  isEncrypted ? Icons.verified_user_rounded : Icons.shield_outlined,
                  color: isEncrypted
                      ? Theme.of(context).colorScheme.secondary
                      : Colors.amber,
                ),
                title: Text(
                  isEncrypted
                      ? 'قاعدة البيانات مشفرة بالكامل (SQLCipher $cipherVersion)'
                      : 'قاعدة البيانات تعمل — جاري التحقق من محرك التشفير',
                ),
                subtitle: Text(
                  snapshot.hasError
                      ? 'خطأ: ${snapshot.error}'
                      : 'البنية المعمارية جاهزة لربط ميزة المهام (Tasks BLoC)',
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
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