import 'package:material_ui/material_ui.dart';

import '../screens/login_screen.dart';
import 'app_session.dart';

/// Returns the saved token, or sends the user back to the login screen.
Future<String?> requireToken(BuildContext context) async {
  final token = await AppSession.store.readToken();
  if (token != null && token.isNotEmpty) return token;

  if (context.mounted) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
  return null;
}

/// Sends the user back to the login screen after a 401.
void goToLogin(BuildContext context) {
  AppSession.store.clearSession();
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    (route) => false,
  );
}
