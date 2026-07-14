import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/sensitive_screen_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('spotter/sensitive_screen');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'enables once and disables after the last active sensitive screen',
    () async {
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call.method);
            return null;
          });

      final controller = SensitiveScreenController();
      await controller.enter();
      await controller.enter();
      await controller.leave();
      await controller.leave();

      expect(calls, ['enable', 'disable']);
    },
  );

  test('ignores platform failures so lifecycle cleanup cannot crash', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          throw PlatformException(code: 'unsupported');
        });

    final controller = SensitiveScreenController();

    await expectLater(controller.enter(), completes);
    await expectLater(controller.leave(), completes);
  });
}
