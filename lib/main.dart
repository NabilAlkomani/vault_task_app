import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/app.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/core/utils/app_bloc_observer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = AppBlocObserver();
  await initDependencies();
  runApp(const VaultTaskApp());
}
