import 'core/configs/environment.dart';
import 'main.dart' show mainCommon;

Future<void> main() => mainCommon(expectedEnvironment: Environment.production);
