import 'dart:math' as math;
import 'dart:ui';

import 'levels.dart';

enum Phase { ready, playing, paused, lost, complete, over }

enum BrickKind { normal, strong, steel, prism }

enum GameEvent { paddle, hit, broken, lost, complete }

class Brick {
  Brick(this.rect, this.kind) : health = kind == BrickKind.strong ? 3 : 1;
  final Rect rect;
  final BrickKind kind;
  int health;
  bool get active => health > 0;
}

class Spark {
  Spark(this.origin, this.kind);
  final Offset origin;
  final BrickKind kind;
  double age = 0;
}

typedef Impact = ({double time, Offset normal, Brick? brick, bool paddle});

class Breaker {
  Breaker(this.level, {List<Brick>? layout})
    : bricks =
          layout ??
          [
            for (final (row, line) in layouts[level - 1].indexed)
              for (final (column, code) in line.split('').indexed)
                if (code != '.')
                  Brick(
                    Rect.fromLTWH(14 + column * 42, 52 + row * 25, 38, 19),
                    switch (code) {
                      's' => BrickKind.strong,
                      '#' => BrickKind.steel,
                      'p' => BrickKind.prism,
                      _ => BrickKind.normal,
                    },
                  ),
          ] {
    dock();
  }

  static const width = 360.0;
  static const height = 540.0;
  static const radius = 5.5;
  static const paddleY = 507.0;
  static const step = 1 / 240;
  final int level;
  final List<Brick> bricks;
  final List<Spark> sparks = [];
  final List<GameEvent> events = [];
  Phase phase = Phase.ready;
  Phase _beforePause = Phase.ready;
  int attempts = 3;
  int score = 0;
  double paddleX = width / 2;
  double boost = 0;
  double flash = 0;
  double _lostTime = 0;
  double _bank = 0;
  Offset ball = Offset.zero;
  Offset velocity = Offset.zero;

  double get paddleWidth => boost > 0 ? 116 : 84;
  Rect get paddle => Rect.fromCenter(
    center: Offset(paddleX, paddleY),
    width: paddleWidth,
    height: 10,
  );
  double get baseSpeed => 234 + (level - 1) * 5.0;
  bool get active => phase == Phase.playing || phase == Phase.lost;

  void dock() {
    ball = Offset(paddleX, paddle.top - radius - 3);
    velocity = Offset.zero;
  }

  void aim(double x) {
    if (phase != Phase.ready && phase != Phase.playing) return;
    paddleX = x.clamp(paddleWidth / 2, width - paddleWidth / 2);
    if (phase == Phase.ready) dock();
  }

  void launch() {
    if (phase != Phase.ready) return;
    velocity = Offset(paddleX <= width / 2 ? .44 : -.44, -.898) * baseSpeed;
    phase = Phase.playing;
  }

  void pause() {
    if (phase != Phase.ready && !active) return;
    _beforePause = phase;
    phase = Phase.paused;
    _bank = 0;
  }

  void resume() {
    if (phase == Phase.paused) phase = _beforePause;
  }

  void advance(double seconds) {
    if (!active) return;
    _bank += seconds.clamp(0.0, .05);
    while (_bank >= step && active) {
      _bank -= step;
      for (final spark in sparks) {
        spark.age += step;
      }
      sparks.removeWhere((spark) => spark.age > .35);
      flash = math.max(0.0, flash - step * 4);
      if (phase == Phase.lost) {
        _lostTime -= step;
        if (_lostTime <= 0) {
          phase = attempts == 0 ? Phase.over : Phase.ready;
          dock();
        }
      } else {
        boost = math.max(0.0, boost - step);
        _move(step);
      }
    }
  }

  void _move(double remaining) {
    for (var i = 0; i < 6 && remaining > 1e-8; i++) {
      Impact? best;
      void offer(double t, Offset n, {Brick? brick, bool paddle = false}) {
        if (t < -1e-8 ||
            t > remaining ||
            (best != null && t >= best!.time - 1e-8) ||
            _dot(velocity, n) >= 0) {
          return;
        }
        best = (
          time: math.max(0.0, t),
          normal: n,
          brick: brick,
          paddle: paddle,
        );
      }

      if (velocity.dx < 0) {
        offer((radius - ball.dx) / velocity.dx, const Offset(1, 0));
      }
      if (velocity.dx > 0) {
        offer((width - radius - ball.dx) / velocity.dx, const Offset(-1, 0));
      }
      if (velocity.dy < 0) {
        offer((radius - ball.dy) / velocity.dy, const Offset(0, 1));
      }

      void check(Rect r, {Brick? brick, bool isPaddle = false}) {
        final travel = velocity * remaining;
        if (!Rect.fromPoints(ball, ball + travel).inflate(radius).overlaps(r)) {
          return;
        }
        void face(
          double t,
          Offset normal,
          double lo,
          double hi,
          bool horizontal,
        ) {
          final p = ball + velocity * t;
          final along = horizontal ? p.dx : p.dy;
          if (along >= lo && along <= hi) {
            offer(t, normal, brick: brick, paddle: isPaddle);
          }
        }

        if (velocity.dy > 0) {
          face(
            (r.top - radius - ball.dy) / velocity.dy,
            const Offset(0, -1),
            r.left,
            r.right,
            true,
          );
        }
        if (!isPaddle) {
          if (velocity.dy < 0) {
            face(
              (r.bottom + radius - ball.dy) / velocity.dy,
              const Offset(0, 1),
              r.left,
              r.right,
              true,
            );
          }
          if (velocity.dx > 0) {
            face(
              (r.left - radius - ball.dx) / velocity.dx,
              const Offset(-1, 0),
              r.top,
              r.bottom,
              false,
            );
          }
          if (velocity.dx < 0) {
            face(
              (r.right + radius - ball.dx) / velocity.dx,
              const Offset(1, 0),
              r.top,
              r.bottom,
              false,
            );
          }
        }
        for (final (c, sx, sy) in [
          (r.topLeft, -1, -1),
          (r.topRight, 1, -1),
          if (!isPaddle) ...[(r.bottomLeft, -1, 1), (r.bottomRight, 1, 1)],
        ]) {
          final delta = ball - c;
          final a = velocity.distanceSquared;
          final b = _dot(delta, velocity);
          final d = b * b - a * (delta.distanceSquared - radius * radius);
          if (d < 0) continue;
          final t = (-b - math.sqrt(d)) / a;
          final n = (delta + velocity * t) / radius;
          if (n.dx * sx >= 0 && n.dy * sy >= 0) {
            offer(t, n, brick: brick, paddle: isPaddle);
          }
        }
      }

      if (velocity.dy > 0) check(paddle, isPaddle: true);
      for (final brick in bricks) {
        if (brick.active) check(brick.rect, brick: brick);
      }
      final impact = best;
      if (impact == null) {
        ball += velocity * remaining;
        if (ball.dy > height + radius) {
          attempts--;
          flash = 1;
          boost = 0;
          _lostTime = .52;
          phase = Phase.lost;
          events.add(GameEvent.lost);
        }
        return;
      }
      ball += velocity * impact.time + impact.normal * .015;
      remaining -= impact.time;
      final speed = velocity.distance;
      if (impact.paddle) {
        var angle =
            ((ball.dx - paddleX) / (paddleWidth / 2)).clamp(-1.0, 1.0) * 1.08;
        if (angle.abs() < .16) angle = angle.isNegative ? -.16 : .16;
        velocity =
            Offset(math.sin(angle), -math.cos(angle)) *
            math.min(baseSpeed + 48, speed + 2);
        flash = .34;
        events.add(GameEvent.paddle);
      } else {
        final reflected =
            velocity - impact.normal * (2 * _dot(velocity, impact.normal));
        var angle = math
            .atan2(reflected.dy.abs(), reflected.dx.abs())
            .clamp(.25, 1.41);
        var direction = Offset(
          math.cos(angle) * (reflected.dx.isNegative ? -1 : 1),
          math.sin(angle) * (reflected.dy.isNegative ? -1 : 1),
        );
        if (_dot(direction, impact.normal) <= 0) {
          angle = math.atan2(reflected.dy, reflected.dx);
          direction = Offset(math.cos(angle), math.sin(angle));
        }
        velocity = direction * speed;
      }
      final brick = impact.brick;
      if (brick != null) {
        if (brick.kind != BrickKind.steel) brick.health--;
        if (brick.active) {
          events.add(GameEvent.hit);
        } else {
          sparks.add(Spark(brick.rect.center, brick.kind));
          events.add(GameEvent.broken);
          score += switch (brick.kind) {
            BrickKind.normal => 10,
            BrickKind.strong => 20,
            BrickKind.prism => 30,
            BrickKind.steel => 0,
          };
          if (brick.kind == BrickKind.prism) {
            boost = 14;
            aim(paddleX);
          }
          if (!bricks.any((b) => b.active && b.kind != BrickKind.steel)) {
            phase = Phase.complete;
            events.add(GameEvent.complete);
            return;
          }
        }
      }
    }
  }

  double _dot(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;
}
