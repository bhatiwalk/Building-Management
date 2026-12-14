/// An error from the API, or a network problem (statusCode 0).
class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode = 0,
    this.fieldErrors = const <String, String>{},
  });

  final String message;
  final int statusCode;
  final Map<String, String> fieldErrors;

  bool get isNetworkError => statusCode == 0;
  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}
