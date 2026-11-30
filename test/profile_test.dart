import 'package:brick_breaker/core/profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'completion, best, and settings survive reload; reset preserves settings',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final profile = Profile(preferences);
      expect(profile.unlocked(2), isFalse);
      await profile.finish(3, 90);
      expect(profile.unlocked(4), isFalse);
      await Future.wait([
        profile.finish(1, 200),
        profile.finish(1, 180),
        profile.settings(effects: false, soundtrack: true, haptics: false),
      ]);
      await preferences.reload();
      final restored = Profile(preferences);
      expect(restored.completed(1), isTrue);
      expect(restored.unlocked(2), isTrue);
      expect(restored.best, 200);
      expect(
        [restored.sound, restored.music, restored.vibration],
        [false, true, false],
      );
      await restored.reset();
      await preferences.reload();
      final reset = Profile(preferences);
      expect(reset.unlocked(2), isFalse);
      expect(reset.best, 0);
      expect(reset.music, isTrue);
    },
  );

  test('malformed or wrong-type saves restore sane defaults', () async {
    for (final value in ['{bad', 23, '{"completed":[1,21,"2"],"best":-3}']) {
      SharedPreferences.setMockInitialValues({Profile.key: value});
      final profile = Profile(await SharedPreferences.getInstance());
      expect(profile.best, 0);
      expect(profile.unlocked(1), isTrue);
      expect(profile.unlocked(21), isFalse);
    }
  });
}
