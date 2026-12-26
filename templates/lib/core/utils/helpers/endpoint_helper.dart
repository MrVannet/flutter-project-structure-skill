/// Makes endpoints safe and easy to group in reports.
abstract final class EndpointHelper {
  static final RegExp _id = RegExp(r'^(\d+|[0-9a-fA-F-]{16,})$');

  /// Drops the query and replaces IDs: `products/7?q=x` becomes
  /// `products/{id}`.
  static String withoutIds(String endPoint, {String placeholder = '{id}'}) =>
      endPoint
          .split('?')
          .first
          .split('/')
          .map((part) => _id.hasMatch(part) ? placeholder : part)
          .join('/');
}
