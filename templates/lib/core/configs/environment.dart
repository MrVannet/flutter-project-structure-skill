/// Keep prod as the shared config-file key and iOS scheme for compatibility.
/// Android uses production, matching android/app/src/production.
enum Environment { sit, uat, preprod, production }

extension EnvironmentExtension on Environment {
  String get nativeFlavor => switch (this) {
    Environment.production => 'prod',
    _ => name,
  };
  String get androidFlavor => name;
  String get iosFlavor => nativeFlavor;
  String nativeFlavorFor({required bool android}) => android ? androidFlavor : iosFlavor;
  String get configFile => 'lib/core/configs/${nativeFlavor}_config.json';
}
