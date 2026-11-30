import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'engine.dart';

const aqua = Color(0xff56f5da);
const violet = Color(0xffada3ff);

Color brickColor(BrickKind kind) => switch (kind) {
  BrickKind.normal => aqua,
  BrickKind.strong => violet,
  BrickKind.steel => const Color(0xff8190aa),
  BrickKind.prism => const Color(0xffffbe70),
};

class BoardPainter extends CustomPainter {
  BoardPainter(this.game, Listenable repaint) : super(repaint: repaint);
  final Breaker game;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / Breaker.width, size.height / Breaker.height);
    const rect = Rect.fromLTWH(0, 0, Breaker.width, Breaker.height);
    canvas.clipRRect(RRect.fromRectAndRadius(rect, const Radius.circular(14)));
    final paint = Paint();
    canvas.drawRect(
      rect,
      paint
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff172240), Color(0xff0b1123)],
        ).createShader(rect),
    );
    paint.shader = null;
    paint.color = const Color(0xff202d48);
    paint.strokeWidth = .65;
    for (var x = 18.0; x < rect.width; x += 18) {
      canvas.drawLine(Offset(x, 0), Offset(x, rect.height), paint);
    }
    for (var y = 18.0; y < rect.height; y += 18) {
      canvas.drawLine(Offset(0, y), Offset(rect.width, y), paint);
    }
    final rail = RRect.fromRectAndRadius(
      rect.deflate(.6),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      rail,
      paint
        ..color = const Color(0xff435476)
        ..style = PaintingStyle.stroke,
    );
    paint.style = PaintingStyle.fill;
    for (final brick in game.bricks) {
      if (!brick.active) continue;
      final r = brick.rect;
      final color = brickColor(brick.kind);
      final shell = RRect.fromRectAndRadius(r, const Radius.circular(4));
      final fill = brick.kind == BrickKind.strong
          ? .45 + brick.health * .16
          : .95;
      paint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: fill),
          Color.lerp(color, const Color(0xff151c3a), .55)!,
        ],
      ).createShader(r);
      canvas.drawRRect(shell, paint);
      paint.shader = null;
      paint.color = const Color(0x88ffffff);
      canvas.drawLine(
        r.topLeft + const Offset(5, 2),
        r.topRight + const Offset(-5, 2),
        paint,
      );
      for (
        var mark = 0;
        mark < (brick.kind == BrickKind.strong ? brick.health : 0);
        mark++
      ) {
        canvas.drawCircle(
          Offset(r.left + 7 + 5 * mark, r.center.dy),
          1.2,
          paint,
        );
      }
      if (brick.kind == BrickKind.steel) {
        canvas.drawLine(
          r.center - const Offset(5, -4),
          r.center + const Offset(5, -4),
          paint..strokeWidth = 1.5,
        );
        paint.strokeWidth = .65;
      }
      if (brick.kind == BrickKind.prism) {
        final star = Path()
          ..moveTo(r.center.dx, r.center.dy - 5)
          ..lineTo(r.center.dx + 4, r.center.dy)
          ..lineTo(r.center.dx, r.center.dy + 5)
          ..lineTo(r.center.dx - 4, r.center.dy)
          ..close();
        canvas.drawPath(star, paint..color = Colors.white);
      }
    }
    for (final spark in game.sparks) {
      paint.color = brickColor(spark.kind)
          .withValues(alpha: (1 - spark.age / .35).clamp(0, 1));
      for (var i = 0; i < 7; i++) {
        final angle = i * math.pi * 2 / 7;
        final distance = 5 + spark.age * (40 + i * 7);
        canvas.drawCircle(
          spark.origin + Offset(math.cos(angle), math.sin(angle)) * distance,
          1.5,
          paint,
        );
      }
    }
    final paddle = game.paddle;
    paint.shader = LinearGradient(
      colors: game.boost > 0
          ? [const Color(0xffffbe70), Colors.white, const Color(0xffffbe70)]
          : [aqua, const Color(0xffe0faff), violet],
    ).createShader(paddle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(paddle, const Radius.circular(5)),
      paint,
    );
    paint.shader = null;
    if (game.phase != Phase.lost && game.phase != Phase.over) {
      paint.shader = RadialGradient(
        colors: [aqua.withValues(alpha: .65), aqua.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: game.ball, radius: 15));
      canvas.drawCircle(game.ball, 15, paint);
      paint.shader = null;
      canvas.drawCircle(
        game.ball,
        Breaker.radius,
        paint..color = const Color(0xfff3ffff),
      );
    }
    if (game.flash > 0) {
      final lost = game.phase == Phase.lost;
      paint.color = (lost ? const Color(0xffff467f) : aqua).withValues(
        alpha: game.flash * .22,
      );
      canvas.drawRect(
        Rect.fromLTWH(0, lost ? 515 : 498, 360, lost ? 25 : 18),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) =>
      oldDelegate.game != game;
}
