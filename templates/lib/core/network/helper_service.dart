import 'package:dio/dio.dart';

import '../storage/secure_storage_service.dart';

/// Network-only helpers. Do not add unrelated code here.
enum HttpMethods { get, post, put, delete }

/// A 2xx response from [AppService].
class HttpResponse {
  final Response response;

  HttpResponse(this.response);
}

/// `Authorization` header value, or null when the user is signed out.
/// Never log the token.
Future<String?> getToken() async {
  final token = await SecureStorageService.getAccessToken();
  return token == null ? null : 'Bearer $token';
}
