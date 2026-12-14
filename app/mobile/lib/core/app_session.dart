import 'api_client.dart';
import 'session_store.dart';

/// One API client and one store for the whole app.
class AppSession {
  static final ApiClient api = ApiClient();
  static final SessionStore store = SessionStore();
}
