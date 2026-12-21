// Host side of the device capture run.
//
// integration_test hands the driver a screenshot of the Flutter view, which has
// no status bar and no device chrome. What the store set needs is the screen as
// the device draws it, so the driver takes the picture itself while the test
// holds the frame on screen: adb on Android, simctl on an iOS Simulator.
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<ProcessResult> _screen() {
  if (Platform.isMacOS) {
    return Process.run(
      'xcrun', ['simctl', 'io', 'booted', 'screenshot', '--type=png', '-'],
      stdoutEncoding: null,
    );
  }
  return Process.run('adb', ['exec-out', 'screencap', '-p'], stdoutEncoding: null);
}

Future<void> main() async {
  await integrationDriver(
    onScreenshot: (String name, List<int> bytes, [Map<String, Object?>? args]) async {
      final out = Directory('store/captures_device')..createSync(recursive: true);
      final shot = await _screen();
      if (shot.exitCode != 0) {
        stderr.writeln('screenshot failed for $name: ${shot.stderr}');
        return false;
      }
      File('${out.path}/$name.png').writeAsBytesSync(shot.stdout as List<int>);
      stdout.writeln('device capture: $name');
      return true;
    },
  );
}
