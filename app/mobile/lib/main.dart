import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'core/push_notifications.dart';
import 'core/session_store.dart';
import 'screens/login_screen.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/splash_screen.dart';
import 'screens/staff_screen.dart';
import 'screens/tenant_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final store = SessionStore();
  final token = await store.readToken();
  final language = await store.readLanguage();
  final user = await store.readUser();

  // Push notifications (system shade). Started in the background so the
  // splash/login screen never waits for the permission dialog. Skipped
  // silently until Firebase is configured; the in-app bell works either way.
  unawaited(initPushNotifications());
  if (token != null && token.isNotEmpty) {
    unawaited(registerPushToken());
  }

  runApp(
    SadguruApp(
      signedIn: token != null && token.isNotEmpty,
      language: language,
      role: user?.role ?? 'tenant',
    ),
  );
}

class SadguruApp extends StatefulWidget {
  const SadguruApp({
    super.key,
    required this.signedIn,
    required this.language,
    this.role = 'tenant',
  });

  final bool signedIn;
  final String language;
  final String role;

  @override
  State<SadguruApp> createState() => _SadguruAppState();
}

class _SadguruAppState extends State<SadguruApp> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // Flash (splash) screen shows the logo for 5 seconds on start.
    Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sadguru Building Management',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: !_ready
          ? const SplashScreen()
          : !widget.signedIn
              ? const LoginScreen()
              : switch (widget.role) {
                  'caretaker' => const StaffScreen(),
                  'owner' => const AdminShell(),
                  _ => TenantShell(language: widget.language),
                },
    );
  }
}
