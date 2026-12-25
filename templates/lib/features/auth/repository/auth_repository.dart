import 'package:flutter/services.dart';

import '../../../core/network/api_endpoints.dart';
import '../../../core/network/app_services.dart';
import '../../../core/network/helper_service.dart';
import '../../../core/network/network_error_model.dart';
import '../../../core/network/result.dart';
import '../../../core/utils/constants.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../model/auth_model.dart';

/// Authentication data access. Calls [AppService] and maps the response.
class AuthRepository {
  Future<Result<AuthModel>> login(LoginRequest request) async {
    final result = await AppService(
      httpMethods: HttpMethods.post,
      endPoint: ApiEndPoint.login,
      data: request.toJson(),
      authenticated: false,
    ).send();

    switch (result) {
      case Failure(:final error):
        return Failure(error);
      case Success(value: final success):
        final body = success.response.data;
        final auth = body is Map<String, dynamic>
            ? AuthModel.fromJson(body)
            : null;
        // A 2xx without an access token is not a login: save nothing.
        if (auth == null || !auth.isValid) {
          return Failure(
            NetworkErrorModel(
              title: Constants.unknownError,
              description: Constants.somethingWentWrong,
              statusCode: success.response.statusCode ?? Constants.codeUnknown,
            ),
          );
        }
        try {
          await SecureStorageService.saveTokens(
            accessToken: auth.accessToken,
            refreshToken: auth.refreshToken,
          );
        } on PlatformException {
          // Not saved means not signed in: report it instead of hanging.
          return Failure(
            NetworkErrorModel(
              title: Constants.unknownError,
              description: Constants.somethingWentWrong,
              statusCode: Constants.codeUnknown,
            ),
          );
        }
        return Success(auth);
    }
  }

  Future<void> logout() => SecureStorageService.clearTokens();
}
