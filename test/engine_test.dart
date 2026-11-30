import 'dart:ui';

import 'package:brick_breaker/game/engine.dart';
import 'package:brick_breaker/game/levels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void place(Breaker game, Offset at, Offset speed) {
    game.phase = Phase.playing;
    game.ball = at;
    game.velocity = speed;
  }

  test('all twenty layouts are distinct and contain destructible bricks', () {
    expect(layouts.map((rows) => rows.join('/')).toSet().length, 20);
    for (var i = 1; i <= 20; i++) {
      expect(layouts[i - 1].every((row) => row.length == 8), isTrue);
      expect(
        Breaker(i).bricks.any((brick) => brick.kind != BrickKind.steel),
        isTrue,
      );
    }
  });

  test('sweeps walls and preserves inward movement', () {
    final game = Breaker(1);
    for (final (point, velocity) in [
      (const Offset(6, 400), const Offset(-320, 70)),
      (const Offset(354, 400), const Offset(320, 70)),
      (const Offset(100, 6), const Offset(70, -320)),
    ]) {
      place(game, point, velocity);
      game.advance(.02);
      expect(
        game.ball.dx,
        inInclusiveRange(Breaker.radius, Breaker.width - Breaker.radius),
      );
      expect(game.ball.dy, greaterThanOrEqualTo(Breaker.radius));
      expect(
        game.velocity.dx * velocity.dx < 0 ||
            game.velocity.dy * velocity.dy < 0,
        isTrue,
      );
    }
  });

  test('paddle aims the bounce and keeps the ball above its top', () {
    final game = Breaker(1);
    game.aim(double.infinity);
    expect(game.paddle.right, Breaker.width);
    place(game, Offset(game.paddleX + 16, 489), const Offset(0, 325));
    game.advance(.04);
    expect(game.velocity.dy, lessThan(0));
    expect(game.velocity.dx, greaterThan(0));
    expect(game.events, [GameEvent.paddle]);
  });

  test('swept brick hits register once, even at a high test velocity', () {
    final brick = Brick(
      const Rect.fromLTWH(125, 105, 38, 19),
      BrickKind.normal,
    );
    final game = Breaker(1, layout: [brick]);
    place(game, const Offset(145, 260), const Offset(0, -50000));
    game.advance(.01);
    expect(brick.active, isFalse);
    expect(game.phase, Phase.complete);
    expect(game.score, 10);
    game.advance(.04);
    expect(game.score, 10);
    expect(game.events, [GameEvent.broken, GameEvent.complete]);
  });

  test('rounded brick corners reflect at the actual contact', () {
    final brick = Brick(
      const Rect.fromLTWH(125, 105, 38, 19),
      BrickKind.normal,
    );
    final game = Breaker(1, layout: [brick]);
    place(game, const Offset(122, 138), const Offset(0, -320));
    game.advance(.04);
    expect(brick.health, 0);
    expect(game.velocity.dx, lessThan(0));
    expect(game.velocity.dy, greaterThan(0));
  });

  test('strong brick takes three impacts and scores only on destruction', () {
    final strong = Brick(
      const Rect.fromLTWH(125, 105, 38, 19),
      BrickKind.strong,
    );
    final steel = Brick(const Rect.fromLTWH(25, 105, 38, 19), BrickKind.steel);
    final game = Breaker(7, layout: [strong, steel]);
    place(game, const Offset(43, 137), const Offset(0, -320));
    game.advance(.04);
    expect(steel.health, 1);
    expect(game.score, 0);
    for (var count = 1; count <= 3; count++) {
      place(game, const Offset(144, 137), const Offset(0, -320));
      game.advance(.04);
      expect(strong.health, 3 - count);
      expect(game.score, count == 3 ? 20 : 0);
    }
    expect(game.phase, Phase.complete);
  });

  test('special bricks widen the paddle and award thirty points', () {
    final game = Breaker(
      8,
      layout: [
        Brick(const Rect.fromLTWH(125, 105, 38, 19), BrickKind.prism),
        Brick(const Rect.fromLTWH(25, 105, 38, 19), BrickKind.normal),
      ],
    );
    place(game, const Offset(144, 137), const Offset(0, -320));
    game.advance(.04);
    expect(game.score, 30);
    expect(game.paddleWidth, 116);
    expect(game.phase, Phase.playing);
  });

  test('three losses exhaust attempts and keep level state until restart', () {
    final game = Breaker(2);
    game.bricks.first.health = 0;
    for (var remaining = 2; remaining >= 0; remaining--) {
      place(game, const Offset(10, 545.4), const Offset(0, 250));
      game.advance(.02);
      expect(game.phase, Phase.lost);
      expect(game.attempts, remaining);
      for (var i = 0; i < 12; i++) {
        game.advance(.05);
      }
      expect(game.phase, remaining == 0 ? Phase.over : Phase.ready);
      expect(game.bricks.first.health, 0);
    }
    final restarted = Breaker(game.level);
    expect(restarted.phase, Phase.ready);
    expect(restarted.attempts, 3);
    expect(restarted.bricks.first.active, isTrue);
  });

  test('pause freezes simulation and resume restores each live phase', () {
    final game = Breaker(1)..pause();
    game.resume();
    expect(game.phase, Phase.ready);
    game.launch();
    game.advance(.02);
    game.pause();
    final frozen = game.ball;
    game.advance(2);
    expect(game.ball, frozen);
    game.resume();
    game.advance(.02);
    expect(game.ball, isNot(frozen));
  });

  test('fixed step produces equivalent motion across frame sizes', () {
    final fastFrames = Breaker(1)..launch();
    final slowFrames = Breaker(1)..launch();
    for (var i = 0; i < 120; i++) {
      fastFrames.advance(1 / 120);
    }
    for (var i = 0; i < 30; i++) {
      slowFrames.advance(1 / 30);
    }
    expect((fastFrames.ball - slowFrames.ball).distance, lessThan(.001));
  });
}
