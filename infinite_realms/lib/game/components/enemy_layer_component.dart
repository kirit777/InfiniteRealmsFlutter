import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/enemy_model.dart';

class EnemyLayerComponent extends Component {
  final List<EnemyEntity> enemies;

  EnemyLayerComponent(this.enemies) : super(priority: 9);

  @override
  void render(Canvas canvas) {
    final Paint fill = Paint()..style = PaintingStyle.fill;
    final Paint outline = Paint()
      ..color = const Color(0xFF0A0D12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    for (final EnemyEntity enemy in enemies) {
      if (!enemy.isAlive) continue;

      final double x = enemy.position.x;
      final double y = enemy.position.y;
      final double r = enemy.radius;
      final bool sleeping = enemy.aiState == EnemyAiState.sleep;
      final double bob = sleeping ? 0.0 : sin(enemy.animPhase) * 2.0;
      final double stride = sleeping ? 0.0 : sin(enemy.animPhase) * 5.0;

      // Ground Contact Shadow
      fill.color = Colors.black.withValues(alpha: 0.36);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y + r * 0.78),
          width: r * 2.35,
          height: r * 0.95,
        ),
        fill,
      );

      // Boss Runic Aura
      if (enemy.isBoss) {
        canvas.drawCircle(
          Offset(x, y),
          r + 9.0,
          Paint()
            ..color = enemy.accentColor.withValues(alpha: 0.16)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          Offset(x, y),
          r + 9.0,
          Paint()
            ..color = enemy.accentColor.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
      }

      canvas.save();
      canvas.translate(x, y + bob);

      final bool flashed = enemy.hitFlashTimer > 0;
      final Color bodyColor = flashed ? Colors.white : enemy.primaryColor;
      final Color detailColor = flashed ? Colors.white : enemy.accentColor;

      switch (enemy.species) {
        case EnemySpecies.wildBoar:
          _renderAnatomicalBoar(
              canvas, fill, outline, r, stride, enemy.facingAngle, bodyColor, detailColor);
          break;

        case EnemySpecies.timberWolf:
          _renderAnatomicalWolf(
              canvas, fill, outline, r, stride, enemy.facingAngle, bodyColor, detailColor);
          break;

        case EnemySpecies.duneScorpion:
          _renderAnatomicalScorpion(
              canvas, fill, outline, r, stride, enemy.facingAngle, bodyColor, detailColor);
          break;

        case EnemySpecies.ancientTreantBoss:
          _renderTreantBoss(canvas, fill, outline, r, stride, bodyColor, detailColor);
          break;

        case EnemySpecies.sandWyrmBoss:
          _renderSandWyrmBoss(
              canvas, fill, outline, r, enemy.animPhase, enemy.facingAngle, bodyColor, detailColor);
          break;

        case EnemySpecies.frostYetiBoss:
          _renderFrostYetiBoss(canvas, fill, outline, r, stride, bodyColor, detailColor);
          break;

        default:
          _renderArmedHumanoid(
              canvas, fill, outline, r, stride, enemy, bodyColor, detailColor);
          break;
      }

      // Eyes (sleeping vs alert)
      final double lookX = cos(enemy.facingAngle) * (r * 0.34);
      final double lookY = sin(enemy.facingAngle) * (r * 0.24);
      if (sleeping) {
        final Paint sleepEye = Paint()
          ..color = const Color(0xFF0F172A)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
            const Offset(-5.5, -2.5), const Offset(-1.5, -2.5), sleepEye);
        canvas.drawLine(
            const Offset(1.5, -2.5), const Offset(5.5, -2.5), sleepEye);
      } else {
        fill.color = enemy.isBoss
            ? const Color(0xFFFFD166)
            : const Color(0xFFFF3B30);
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(lookX - 3.4, -2.5 + lookY), width: 3.4, height: 2.4),
          fill,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(lookX + 3.4, -2.5 + lookY), width: 3.4, height: 2.4),
          fill,
        );
      }

      canvas.restore();

      // AI State Indicator Badge (!, ?, Zzz)
      String? stateTag;
      Color tagColor = Colors.white;
      if (sleeping) {
        stateTag = 'Zzz';
        tagColor = const Color(0xFF90E0EF);
      } else if (enemy.aiState == EnemyAiState.search) {
        stateTag = '?';
        tagColor = const Color(0xFFF4C96B);
      } else if (enemy.aiState == EnemyAiState.retreat) {
        stateTag = '!';
        tagColor = const Color(0xFF4CC9F0);
      }

      if (stateTag != null) {
        _drawText(
          canvas,
          stateTag,
          Offset(x, y - r - 22),
          color: tagColor,
          fontSize: 11,
        );
      }

      // Health Bar & Boss Title
      if (enemy.isBoss || enemy.health < enemy.maxHealth) {
        final double barW = enemy.isBoss ? 64.0 : 38.0;
        final double barH = enemy.isBoss ? 6.5 : 4.8;
        final double ratio = (enemy.health / enemy.maxHealth).clamp(0.0, 1.0);
        final Rect bg = Rect.fromCenter(
          center: Offset(x, y - r - 11),
          width: barW,
          height: barH,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(bg, const Radius.circular(3)),
          Paint()..color = Colors.black.withValues(alpha: 0.85),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bg.left, bg.top, barW * ratio, barH),
            const Radius.circular(3),
          ),
          Paint()
            ..color = enemy.isBoss
                ? const Color(0xFFF4C96B)
                : const Color(0xFFE63946),
        );

        if (enemy.isBoss) {
          _drawText(
            canvas,
            enemy.name,
            Offset(x, y - r - 25),
            color: const Color(0xFFF4C96B),
            fontSize: 10.5,
          );
        }
      }
    }
  }

  void _renderAnatomicalBoar(
    Canvas canvas,
    Paint fill,
    Paint outline,
    double r,
    double stride,
    double facingAngle,
    Color bodyColor,
    Color detailColor,
  ) {
    // 4 Articulated Legs & Hooves
    for (final double lx in [-r * 0.65, r * 0.55]) {
      for (final int side in [-1, 1]) {
        final double footY = r * 0.65 + (lx < 0 ? -stride : stride) * side * 0.5;
        final RRect leg = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(lx, footY), width: 5.5, height: 9.0),
          const Radius.circular(2.5),
        );
        fill.color = const Color(0xFF3E2723);
        canvas.drawRRect(leg, fill);
        canvas.drawRRect(leg, outline);
      }
    }

    // Muscular Haunch & Shoulder Torso
    final Rect torso = Rect.fromCenter(
        center: Offset.zero, width: r * 2.35, height: r * 1.65);
    fill.color = bodyColor;
    canvas.drawOval(torso, fill);
    canvas.drawOval(torso, outline);

    // Spiky Dorsal Bristle Mane
    final Path bristles = Path()
      ..moveTo(-r * 0.75, -r * 0.55)
      ..lineTo(-r * 0.45, -r * 0.98)
      ..lineTo(-r * 0.15, -r * 0.65)
      ..lineTo(r * 0.15, -r * 0.98)
      ..lineTo(r * 0.45, -r * 0.65)
      ..close();
    fill.color = const Color(0xFF2B1D16);
    canvas.drawPath(bristles, fill);

    // Snout Plate & Curved Ivory Tusks
    final double fx = cos(facingAngle) * r * 0.85;
    final double fy = sin(facingAngle) * r * 0.55;
    fill.color = const Color(0xFF8D6E63);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(fx, fy + 1), width: 11, height: 8.5),
      fill,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(fx, fy + 1), width: 11, height: 8.5),
      outline,
    );

    // Curved Ivory Tusks
    for (final int side in [-1, 1]) {
      final Path tusk = Path()
        ..moveTo(fx + side * 4.0, fy + 2)
        ..quadraticBezierTo(fx + side * 8.5, fy - 1, fx + side * 6.5, fy - 6.5)
        ..lineTo(fx + side * 3.2, fy - 1.5)
        ..close();
      fill.color = detailColor;
      canvas.drawPath(tusk, fill);
      canvas.drawPath(tusk, outline);
    }
  }

  void _renderAnatomicalWolf(
    Canvas canvas,
    Paint fill,
    Paint outline,
    double r,
    double stride,
    double facingAngle,
    Color bodyColor,
    Color detailColor,
  ) {
    // 4 Paws
    for (final double lx in [-r * 0.55, r * 0.55]) {
      final RRect paw = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(lx, r * 0.68 + (lx < 0 ? -stride : stride) * 0.6),
            width: 5.0,
            height: 9.5),
        const Radius.circular(2.5),
      );
      fill.color = const Color(0xFF1E293B);
      canvas.drawRRect(paw, fill);
      canvas.drawRRect(paw, outline);
    }

    // Bushy Flowing Tail
    final double tailX = -cos(facingAngle) * r * 0.95;
    final Path tail = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(tailX, -6, tailX * 1.25, 4)
      ..quadraticBezierTo(tailX * 0.6, 8, 0, 4)
      ..close();
    fill.color = bodyColor;
    canvas.drawPath(tail, fill);
    canvas.drawPath(tail, outline);

    // Muscular Lupine Chest & Fur Ruff
    final Rect body = Rect.fromCenter(
        center: Offset.zero, width: r * 2.15, height: r * 1.55);
    fill.color = bodyColor;
    canvas.drawOval(body, fill);
    canvas.drawOval(body, outline);

    // Silver-Grey Neck Mane
    fill.color = detailColor;
    canvas.drawCircle(Offset(cos(facingAngle) * 3, -1), r * 0.68, fill);

    // Pointed Predatory Ears
    for (final int side in [-1, 1]) {
      final Path ear = Path()
        ..moveTo(side * r * 0.30, -r * 0.50)
        ..lineTo(side * r * 0.72, -r * 1.22)
        ..lineTo(side * r * 0.85, -r * 0.32)
        ..close();
      fill.color = bodyColor;
      canvas.drawPath(ear, fill);
      canvas.drawPath(ear, outline);
    }
  }

  void _renderAnatomicalScorpion(
    Canvas canvas,
    Paint fill,
    Paint outline,
    double r,
    double stride,
    double facingAngle,
    Color bodyColor,
    Color detailColor,
  ) {
    // 6 Jointed Arachnid Legs
    final Paint legPaint = Paint()
      ..color = const Color(0xFF78350F)
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round;
    for (final int side in [-1, 1]) {
      for (int i = -1; i <= 1; i++) {
        final double dy = i * 4.5;
        final double kneeX = side * r * 1.05;
        final double footX = side * r * 1.38;
        final double footY = dy + stride * 0.35 * (i.isEven ? 1 : -1);
        canvas.drawLine(Offset(side * r * 0.4, dy), Offset(kneeX, dy - 3), legPaint);
        canvas.drawLine(Offset(kneeX, dy - 3), Offset(footX, footY), legPaint);
      }
    }

    // Segmented Chitin Carapace
    for (int seg = -1; seg <= 1; seg++) {
      final Rect plate = Rect.fromCenter(
        center: Offset(0, seg * 4.2),
        width: r * (1.85 - seg.abs() * 0.25),
        height: r * 0.85,
      );
      fill.color = bodyColor;
      canvas.drawOval(plate, fill);
      canvas.drawOval(plate, outline);
    }

    // Twin Serrated Pincers
    for (final int side in [-1, 1]) {
      final Offset clawCenter = Offset(side * r * 0.82, r * 0.65);
      fill.color = detailColor;
      canvas.drawOval(
        Rect.fromCenter(center: clawCenter, width: 8.5, height: 11.0),
        fill,
      );
      canvas.drawOval(
        Rect.fromCenter(center: clawCenter, width: 8.5, height: 11.0),
        outline,
      );
    }

    // Curved Segmented Venom Tail & Glowing Stinger
    fill.color = bodyColor;
    canvas.drawCircle(Offset(0, -r * 0.68), 4.8, fill);
    canvas.drawCircle(Offset(0, -r * 0.68), 4.8, outline);
    fill.color = const Color(0xFFA3E635);
    canvas.drawCircle(Offset(0, -r * 1.08), 4.2, fill);
    canvas.drawCircle(Offset(0, -r * 1.08), 4.2, outline);
  }

  void _renderArmedHumanoid(
    Canvas canvas,
    Paint fill,
    Paint outline,
    double r,
    double stride,
    EnemyEntity enemy,
    Color bodyColor,
    Color detailColor,
  ) {
    // Boots
    for (final int side in [-1, 1]) {
      final RRect boot = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(side * r * 0.36, r * 0.72 + side * stride * 0.75),
            width: 6.5,
            height: 8.0),
        const Radius.circular(3),
      );
      fill.color = const Color(0xFF1F2937);
      canvas.drawRRect(boot, fill);
      canvas.drawRRect(boot, outline);
    }

    // Armored Torso & Shoulder Plates
    final RRect torso = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 1), width: r * 1.75, height: r * 1.65),
      const Radius.circular(5),
    );
    fill.color = bodyColor;
    canvas.drawRRect(torso, fill);
    canvas.drawRRect(torso, outline);

    for (final int side in [-1, 1]) {
      fill.color = detailColor;
      canvas.drawCircle(Offset(side * r * 0.85, -2), 4.4, fill);
      canvas.drawCircle(Offset(side * r * 0.85, -2), 4.4, outline);
    }

    // Head & Helm / Hood
    fill.color = const Color(0xFFD6A37A);
    canvas.drawCircle(Offset(0, -r * 0.55), r * 0.52, fill);
    canvas.drawCircle(Offset(0, -r * 0.55), r * 0.52, outline);

    fill.color = detailColor;
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(0, -r * 0.62), width: r * 1.12, height: r * 0.98),
      pi,
      pi,
      true,
      fill,
    );

    // Sculpted Weapon in Hand
    canvas.save();
    canvas.rotate(enemy.facingAngle);
    if (enemy.isRanged) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(r * 0.85, 0), width: 10, height: 20),
        -pi * 0.45,
        pi * 0.9,
        false,
        Paint()
          ..color = const Color(0xFFFBBF24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    } else {
      fill.color = const Color(0xFFE2E8F0);
      canvas.drawRect(Rect.fromLTWH(r * 0.65, -2.0, 14, 4.0), fill);
      canvas.drawRect(Rect.fromLTWH(r * 0.65, -2.0, 14, 4.0), outline);
    }
    canvas.restore();
  }

  void _renderTreantBoss(
    Canvas canvas,
    Paint fill,
    Paint outline,
    double r,
    double stride,
    Color bodyColor,
    Color detailColor,
  ) {
    // Gnarled Root Feet
    for (final int side in [-1, 1]) {
      final RRect root = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(side * r * 0.45, r * 0.72 + side * stride * 0.5),
            width: 11,
            height: 13),
        const Radius.circular(4),
      );
      fill.color = const Color(0xFF3E2723);
      canvas.drawRRect(root, fill);
      canvas.drawRRect(root, outline);
    }

    // Bark Trunk Body
    final RRect trunk = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: r * 1.85, height: r * 1.9),
      const Radius.circular(9),
    );
    fill.color = const Color(0xFF4E342E);
    canvas.drawRRect(trunk, fill);
    canvas.drawRRect(trunk, outline);

    // Glowing Emerald Heartwood Core
    fill.color = detailColor;
    canvas.drawCircle(const Offset(0, 2), r * 0.42, fill);

    // Leafy Canopy Crown
    for (final Offset c in [
      Offset(-r * 0.55, -r * 0.75),
      Offset(r * 0.55, -r * 0.75),
      Offset(0, -r * 0.95),
    ]) {
      fill.color = bodyColor;
      canvas.drawCircle(c, r * 0.52, fill);
      canvas.drawCircle(c, r * 0.52, outline);
    }
  }

  void _renderSandWyrmBoss(
    Canvas canvas,
    Paint fill,
    Paint outline,
    double r,
    double phase,
    double facingAngle,
    Color bodyColor,
    Color detailColor,
  ) {
    // Coiled Armored Dune Segments
    for (int i = 3; i >= 0; i--) {
      final double sway = sin(phase + i * 0.8) * 5.0;
      final double segR = r * (1.0 - i * 0.14);
      final Offset pos = Offset(sway, -i * 6.0);
      fill.color = i.isEven ? bodyColor : detailColor;
      canvas.drawCircle(pos, segR, fill);
      canvas.drawCircle(pos, segR, outline);
    }

    // Serrated Mandibles
    for (final int side in [-1, 1]) {
      final Path jaw = Path()
        ..moveTo(side * r * 0.45, r * 0.35)
        ..quadraticBezierTo(
            side * r * 0.95, r * 0.85, side * r * 0.35, r * 1.15)
        ..lineTo(side * r * 0.25, r * 0.55)
        ..close();
      fill.color = const Color(0xFFFEF08A);
      canvas.drawPath(jaw, fill);
      canvas.drawPath(jaw, outline);
    }
  }

  void _renderFrostYetiBoss(
    Canvas canvas,
    Paint fill,
    Paint outline,
    double r,
    double stride,
    Color bodyColor,
    Color detailColor,
  ) {
    // Heavy Yeti Legs
    for (final int side in [-1, 1]) {
      final RRect leg = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(side * r * 0.45, r * 0.72 + side * stride * 0.5),
            width: 11,
            height: 13),
        const Radius.circular(4),
      );
      fill.color = const Color(0xFF475569);
      canvas.drawRRect(leg, fill);
      canvas.drawRRect(leg, outline);
    }

    // Massive Fur Torso & Glacial Shoulder Spikes
    fill.color = bodyColor;
    canvas.drawCircle(Offset.zero, r, fill);
    canvas.drawCircle(Offset.zero, r, outline);

    for (final int side in [-1, 1]) {
      final Path horn = Path()
        ..moveTo(side * r * 0.45, -r * 0.55)
        ..quadraticBezierTo(
            side * r * 1.15, -r * 1.1, side * r * 0.85, -r * 1.38)
        ..lineTo(side * r * 0.28, -r * 0.78)
        ..close();
      fill.color = detailColor;
      canvas.drawPath(horn, fill);
      canvas.drawPath(horn, outline);
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          shadows: const [
            Shadow(color: Colors.black, blurRadius: 4, offset: Offset(0, 1)),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
        canvas, Offset(center.dx - tp.width * 0.5, center.dy - tp.height * 0.5));
  }
}