import 'package:flutter/material.dart';

import 'data/app_store.dart';
import 'screens/home_shell.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.init();
  runApp(SildayInvoicesApp(store: store));
}

class SildayInvoicesApp extends StatelessWidget {
  final AppStore store;
  final bool showSplash;

  const SildayInvoicesApp({
    super.key,
    required this.store,
    this.showSplash = true,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Silday Invoices',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: showSplash ? SplashScreen(store: store) : HomeShell(store: store),
    );
  }
}
