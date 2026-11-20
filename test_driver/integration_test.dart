import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Driver for the on-device run.
///
/// Every screenshot the test asks for is written into the project's
/// screenshots folder, which is where the images used in the report come
/// from. Taking them this way rather than by hand means the same run can be
/// repeated and the figures regenerated after a change to a screen.
Future<void> main() async {
  await integrationDriver(
    onScreenshot: (
      String name,
      List<int> bytes, [
      Map<String, Object?>? args,
    ]) async {
      final File file = File('screenshots/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
      return true;
    },
  );
}
