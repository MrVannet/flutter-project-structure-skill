import '../utils/constants.dart';

class NetworkErrorModel {
  final String title;
  final String description;
  final int statusCode;

  NetworkErrorModel({
    required this.title,
    required this.description,
    required this.statusCode,
  });

  /// Parses an API error body. [statusCode] falls back to the HTTP status.
  /// Fields of an unexpected type are ignored, not thrown on.
  factory NetworkErrorModel.fromJson(
    Map<String, dynamic> json, {
    int? statusCode,
  }) {
    String? text(Object? value) => value is String ? value : null;
    final code = json['statusCode'];
    return NetworkErrorModel(
      title: text(json['title']) ?? Constants.unknownError,
      description:
          text(json['message']) ??
          text(json['error']) ??
          Constants.somethingWentWrong,
      statusCode: code is int ? code : statusCode ?? 500,
    );
  }
}
