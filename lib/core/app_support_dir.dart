import 'package:path_provider/path_provider.dart';

Future<String> appSupportDir() async {
  final dir = await getApplicationSupportDirectory();
  await dir.create(recursive: true);
  return dir.path;
}
