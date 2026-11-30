import 'package:brick_breaker/app.dart';
import 'package:brick_breaker/core/profile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Profile> start(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final profile = Profile(await SharedPreferences.getInstance());
  await tester.pumpWidget(PrismApp(profile: profile));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return profile;
}

Future<void> tapLabel(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('startup, main menu, information routes and settings reset', (
    tester,
  ) async {
    final profile = await start(tester, const Size(360, 640));
    expect(find.text('Play'), findsOneWidget);
    for (final page in [
      'About',
      'Contact Us',
      'Privacy Policy',
      'Terms and Conditions',
    ]) {
      await tapLabel(tester, page);
      expect(find.text(page), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    await tapLabel(tester, 'Level Selection');
    expect(find.text('Level 1'), findsOneWidget);
    await tapLabel(tester, 'Level 2');
    expect(find.text('Level Selection'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapLabel(tester, 'Settings');
    await tapLabel(tester, 'Music');
    expect(profile.music, isTrue);
    await profile.recordScore(100);
    await tapLabel(tester, 'Reset Progress');
    await tapLabel(tester, 'Cancel');
    expect(profile.best, 100);
    await tapLabel(tester, 'Reset Progress');
    await tapLabel(tester, 'Reset');
    expect(profile.best, 0);
    expect(profile.music, isTrue);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 520),
    const Size(800, 920),
    const Size(720, 420),
  ]) {
    testWidgets('drag, launch and lifecycle pause at $size', (tester) async {
      await start(tester, size);
      await tapLabel(tester, 'Play');
      expect(find.text('Drag to aim · Tap to launch'), findsOneWidget);
      final board = find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter?.runtimeType.toString() == 'BoardPainter',
      );
      final rect = tester.getRect(board);
      await tester.dragFrom(
        rect.center + const Offset(0, 20),
        const Offset(40, 0),
      );
      await tester.tapAt(rect.center + const Offset(-25, -50));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Launch'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(find.text('Paused'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Sound Settings');
      await tapLabel(tester, 'Done');
      await tapLabel(tester, 'Restart Level');
      expect(find.text('Launch'), findsOneWidget);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tapLabel(tester, 'Main Menu');
      expect(find.text('Play'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
