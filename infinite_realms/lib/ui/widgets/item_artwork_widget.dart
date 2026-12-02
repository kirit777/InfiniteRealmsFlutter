import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../assets/game_sprite_bank.dart';

class ItemArtworkWidget extends StatelessWidget {
  final String itemId;
  final double size;

  const ItemArtworkWidget({
    super.key,
    required this.itemId,
    this.size = 32.0,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: GameSpriteBank.instance.loadedCountNotifier,
      builder: (context, _, __) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _ItemArtworkCustomPainter(itemId),
          ),
        );
      },
    );
  }
}

class _ItemArtworkCustomPainter extends CustomPainter {
  final String itemId;

  const _ItemArtworkCustomPainter(this.itemId);

  @override
  void paint(Canvas canvas, Size size) {
    ItemArtworkPainter.paintItem(
      canvas,
      Offset.zero & size,
      itemId,
    );
  }

  @override
  bool shouldRepaint(covariant _ItemArtworkCustomPainter oldDelegate) {
    return oldDelegate.itemId != itemId;
  }
}

class ItemArtworkPainter {
  ItemArtworkPainter._();

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.medium;

  static void paintItem(Canvas canvas, Rect bounds, String itemId) {
    final double s = min(bounds.width, bounds.height);
    if (s <= 0) return;

    // 1. Render 128x128 GPU `ui.Image` Sprite Texture
    final ui.Image? sprite =
        GameSpriteBank.instance.getSprite('item_$itemId');
    if (sprite != null) {
      final Rect src = Rect.fromLTWH(
        0,
        0,
        sprite.width.toDouble(),
        sprite.height.toDouble(),
      );
      canvas.drawImageRect(sprite, src, bounds, _spritePaint);
      return;
    }

    // 2. Procedural bake / fallback
    paintProceduralItem(canvas, bounds, itemId);
  }

  static void paintProceduralItem(Canvas canvas, Rect bounds, String itemId) {
    final double s = min(bounds.width, bounds.height);
    if (s <= 0) return;

    final Offset c = bounds.center;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    final double scale = s / 32.0;
    canvas.scale(scale, scale);

    final Paint fill = Paint()..style = PaintingStyle.fill;
    final Paint stroke = Paint()
      ..color = const Color(0xFF0A0E17)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    switch (itemId) {
      case 'wood':
        _drawWoodLog(canvas, fill, stroke);
        break;
      case 'stone':
        _drawGraniteStone(canvas, fill, stroke);
        break;
      case 'fiber':
        _drawPlantFiber(canvas, fill, stroke);
        break;
      case 'iron_ore':
        _drawOreChunk(canvas, fill, stroke, const Color(0xFFD9824E),
            const Color(0xFFFFB703));
        break;
      case 'gold_ore':
        _drawOreChunk(
            canvas, fill, stroke, const Color(0xFFFFCA28), Colors.white);
        break;
      case 'aether_shard':
        final Path shard = Path()
          ..moveTo(0, -13)
          ..lineTo(8, -2)
          ..lineTo(4, 12)
          ..lineTo(-5, 11)
          ..lineTo(-8, -3)
          ..close();
        fill.color = const Color(0xFFC77DFF);
        canvas.drawPath(shard, fill);
        fill.color = const Color(0xFF4CC9F0);
        canvas.drawPath(
          Path()
            ..moveTo(0, -13)
            ..lineTo(5, -2)
            ..lineTo(0, 7)
            ..lineTo(-4, -2)
            ..close(),
          fill,
        );
        canvas.drawPath(shard, stroke);
        fill.color = Colors.white;
        canvas.drawCircle(const Offset(-2, -5), 1.5, fill);
        break;
      case 'ember_relic':
        fill.color = const Color(0xFF7F1D1D);
        canvas.drawCircle(Offset.zero, 10.5, fill);
        canvas.drawCircle(Offset.zero, 10.5, stroke);
        fill.color = const Color(0xFFFF6B35);
        canvas.drawCircle(Offset.zero, 7.0, fill);
        fill.color = const Color(0xFFFFD166);
        canvas.drawCircle(Offset.zero, 3.8, fill);
        break;
      case 'tide_relic':
        fill.color = const Color(0xFF005F73);
        canvas.drawCircle(Offset.zero, 10.5, fill);
        canvas.drawCircle(Offset.zero, 10.5, stroke);
        fill.color = const Color(0xFF4CC9F0);
        canvas.drawCircle(Offset.zero, 7.0, fill);
        fill.color = Colors.white;
        canvas.drawCircle(const Offset(-2.2, -2.2), 2.2, fill);
        break;
      case 'iron_ingot':
        _drawIngot(canvas, fill, stroke, const Color(0xFF90A4AE),
            const Color(0xFFECEFF1));
        break;
      case 'gold_ingot':
        _drawIngot(canvas, fill, stroke, const Color(0xFFF59E0B),
            const Color(0xFFFEF08A));
        break;
      case 'iron_arrow':
        _drawArrow(canvas, fill, stroke);
        break;
      case 'wild_berries':
        _drawWildBerries(canvas, fill, stroke);
        break;
      case 'roasted_berries':
        _drawRoastedBerries(canvas, fill, stroke);
        break;
      case 'raw_fish':
        _drawFish(canvas, fill, stroke, cooked: false);
        break;
      case 'cooked_fish':
        _drawFish(canvas, fill, stroke, cooked: true);
        break;
      case 'healing_salve':
        _drawHealingPotion(canvas, fill, stroke);
        break;
      case 'waterskin_full':
        _drawWaterskin(canvas, fill, stroke, full: true);
        break;
      case 'waterskin_empty':
        _drawWaterskin(canvas, fill, stroke, full: false);
        break;
      case 'rusty_sword':
        _drawSword(canvas, fill, stroke,
            bladeColor: const Color(0xFFB0BEC5),
            guardColor: const Color(0xFFA47148));
        break;
      case 'iron_sword':
        _drawSword(canvas, fill, stroke,
            bladeColor: const Color(0xFFE0F7FA),
            guardColor: const Color(0xFFF4C96B),
            gleaming: true);
        break;
      case 'wooden_bow':
        _drawBow(canvas, fill, stroke,
            limbColor: const Color(0xFFA47148), warbow: false);
        break;
      case 'hunter_bow':
        _drawBow(canvas, fill, stroke,
            limbColor: const Color(0xFF4CC9F0), warbow: true);
        break;
      case 'stone_axe':
        _drawAxe(canvas, fill, stroke,
            headColor: const Color(0xFF90A4AE), doubleBit: false);
        break;
      case 'iron_axe':
        _drawAxe(canvas, fill, stroke,
            headColor: const Color(0xFFCFD8DC), doubleBit: true);
        break;
      case 'stone_pickaxe':
        _drawPickaxe(canvas, fill, stroke, headColor: const Color(0xFF90A4AE));
        break;
      case 'iron_pickaxe':
        _drawPickaxe(canvas, fill, stroke, headColor: const Color(0xFF90E0EF));
        break;
      case 'fishing_rod':
        _drawFishingRod(canvas, fill, stroke);
        break;
      case 'leather_tunic':
        _drawArmor(canvas, fill, stroke, isPlate: false);
        break;
      case 'iron_chestplate':
        _drawArmor(canvas, fill, stroke, isPlate: true);
        break;
      case 'swiftwind_charm':
        _drawWindCharm(canvas, fill, stroke);
        break;
      case 'campfire_kit':
        _drawCampfireKit(canvas, fill, stroke);
        break;
      case 'workbench_kit':
        _drawWorkbenchKit(canvas, fill, stroke);
        break;
      default:
        fill.color = const Color(0xFFF4C96B);
        canvas.drawCircle(Offset.zero, 8, fill);
        canvas.drawCircle(Offset.zero, 8, stroke);
        break;
    }

    canvas.restore();
  }

  static void _drawWoodLog(Canvas canvas, Paint fill, Paint stroke) {
    canvas.save();
    canvas.rotate(-0.45);
    final RRect body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 24, height: 11),
      const Radius.circular(4),
    );
    fill.color = const Color(0xFF6F4518);
    canvas.drawRRect(body, fill);
    fill.color = const Color(0xFF8B5A2B);
    canvas.drawRect(const Rect.fromLTWH(-10, -3.5, 18, 3), fill);
    canvas.drawRRect(body, stroke);

    fill.color = const Color(0xFFE6CCB2);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(9, 0), width: 6.5, height: 10.5),
        fill);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(9, 0), width: 6.5, height: 10.5),
        stroke);
    fill.color = const Color(0xFFB08968);
    canvas.drawCircle(const Offset(9, 0), 1.5, fill);
    canvas.restore();
  }

  static void _drawGraniteStone(Canvas canvas, Paint fill, Paint stroke) {
    final Path rock = Path()
      ..moveTo(-11, 5)
      ..lineTo(-9, -6)
      ..lineTo(-1, -11)
      ..lineTo(9, -7)
      ..lineTo(12, 4)
      ..lineTo(4, 10)
      ..lineTo(-7, 9)
      ..close();
    fill.color = const Color(0xFF6C757D);
    canvas.drawPath(rock, fill);

    final Path facet = Path()
      ..moveTo(-9, -6)
      ..lineTo(-1, -11)
      ..lineTo(5, -3)
      ..lineTo(-4, 0)
      ..close();
    fill.color = const Color(0xFFADB5BD);
    canvas.drawPath(facet, fill);
    canvas.drawPath(rock, stroke);
  }

  static void _drawPlantFiber(Canvas canvas, Paint fill, Paint stroke) {
    canvas.save();
    canvas.rotate(0.4);
    for (final double offset in const [-3.5, 0.0, 3.5]) {
      final RRect reed = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(offset, 0), width: 3.4, height: 24),
        const Radius.circular(1.7),
      );
      fill.color =
          offset == 0 ? const Color(0xFF95D5B2) : const Color(0xFF52B788);
      canvas.drawRRect(reed, fill);
      canvas.drawRRect(reed, stroke);
    }
    fill.color = const Color(0xFFD4A373);
    canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 12, height: 4), fill);
    canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 12, height: 4), stroke);
    canvas.restore();
  }

  static void _drawOreChunk(
    Canvas canvas,
    Paint fill,
    Paint stroke,
    Color veinColor,
    Color glintColor,
  ) {
    _drawGraniteStone(canvas, fill, stroke);
    for (final Offset pos in const [
      Offset(-4, -3),
      Offset(4, -2),
      Offset(0, 4),
      Offset(6, 4),
    ]) {
      final Path crystal = Path()
        ..moveTo(pos.dx, pos.dy - 3.6)
        ..lineTo(pos.dx + 3.4, pos.dy)
        ..lineTo(pos.dx, pos.dy + 3.6)
        ..lineTo(pos.dx - 3.4, pos.dy)
        ..close();
      fill.color = veinColor;
      canvas.drawPath(crystal, fill);
      canvas.drawPath(crystal, stroke);
      fill.color = glintColor;
      canvas.drawCircle(Offset(pos.dx - 0.8, pos.dy - 1.0), 1.0, fill);
    }
  }

  static void _drawIngot(
    Canvas canvas,
    Paint fill,
    Paint stroke,
    Color baseColor,
    Color topColor,
  ) {
    final Path outer = Path()
      ..moveTo(-12, 5)
      ..lineTo(-7, -6)
      ..lineTo(11, -6)
      ..lineTo(13, 5)
      ..lineTo(6, 9)
      ..lineTo(-9, 9)
      ..close();
    fill.color = baseColor;
    canvas.drawPath(outer, fill);

    final Path topFace = Path()
      ..moveTo(-7, -6)
      ..lineTo(11, -6)
      ..lineTo(7, 1)
      ..lineTo(-10, 1)
      ..close();
    fill.color = topColor;
    canvas.drawPath(topFace, fill);
    canvas.drawPath(outer, stroke);
  }

  static void _drawArrow(Canvas canvas, Paint fill, Paint stroke) {
    canvas.save();
    canvas.rotate(-0.78);
    fill.color = const Color(0xFFD4A373);
    canvas.drawRect(const Rect.fromLTWH(-12, -1.3, 21, 2.6), fill);
    canvas.drawRect(const Rect.fromLTWH(-12, -1.3, 21, 2.6), stroke);
    fill.color = const Color(0xFFE63946);
    canvas.drawPath(
      Path()
        ..moveTo(-13, -1.3)
        ..lineTo(-8, -4.8)
        ..lineTo(-6, -1.3)
        ..close(),
      fill,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-13, 1.3)
        ..lineTo(-8, 4.8)
        ..lineTo(-6, 1.3)
        ..close(),
      fill,
    );
    final Path head = Path()
      ..moveTo(14, 0)
      ..lineTo(7, -4.5)
      ..lineTo(8.5, 0)
      ..lineTo(7, 4.5)
      ..close();
    fill.color = const Color(0xFF90E0EF);
    canvas.drawPath(head, fill);
    canvas.drawPath(head, stroke);
    canvas.restore();
  }

  static void _drawWildBerries(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = const Color(0xFF40916C);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(-4, -6), width: 10, height: 6),
        fill);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(4, -6), width: 10, height: 6),
        fill);

    for (final Offset pos in const [
      Offset(-4.5, 1),
      Offset(4.5, 1),
      Offset(0, -3),
      Offset(0, 6),
    ]) {
      fill.color = const Color(0xFFE63946);
      canvas.drawCircle(pos, 4.4, fill);
      canvas.drawCircle(pos, 4.4, stroke);
      fill.color = Colors.white;
      canvas.drawCircle(Offset(pos.dx - 1.3, pos.dy - 1.4), 1.2, fill);
    }
  }

  static void _drawRoastedBerries(Canvas canvas, Paint fill, Paint stroke) {
    final Path bowl = Path()
      ..moveTo(-12, 0)
      ..quadraticBezierTo(-10, 11, 0, 11)
      ..quadraticBezierTo(10, 11, 12, 0)
      ..close();
    fill.color = const Color(0xFF8B5A2B);
    canvas.drawPath(bowl, fill);
    canvas.drawPath(bowl, stroke);

    fill.color = const Color(0xFFFF4D6D);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -1), width: 20, height: 7),
        fill);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -1), width: 20, height: 7),
        stroke);

    final Paint steam = Paint()
      ..color = Colors.white70
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-4, -6), const Offset(-3, -11), steam);
    canvas.drawLine(const Offset(3, -6), const Offset(4, -12), steam);
  }

  static void _drawFish(Canvas canvas, Paint fill, Paint stroke,
      {required bool cooked}) {
    canvas.save();
    canvas.rotate(-0.35);
    final Path tail = Path()
      ..moveTo(-8, 0)
      ..lineTo(-14, -6)
      ..lineTo(-12, 0)
      ..lineTo(-14, 6)
      ..close();
    fill.color = cooked ? const Color(0xFFD97706) : const Color(0xFF38BDF8);
    canvas.drawPath(tail, fill);
    canvas.drawPath(tail, stroke);

    final Rect body =
        Rect.fromCenter(center: const Offset(1, 0), width: 20, height: 11);
    fill.color = cooked ? const Color(0xFFF4A261) : const Color(0xFF4CC9F0);
    canvas.drawOval(body, fill);
    canvas.drawOval(body, stroke);

    if (cooked) {
      final Paint sear = Paint()
        ..color = const Color(0xFF7F4F24)
        ..strokeWidth = 1.6;
      canvas.drawLine(const Offset(-2, -4), const Offset(-2, 4), sear);
      canvas.drawLine(const Offset(2, -4), const Offset(2, 4), sear);
      canvas.drawLine(const Offset(6, -3), const Offset(6, 3), sear);
    } else {
      fill.color = Colors.white;
      canvas.drawCircle(const Offset(7, -1.5), 2.0, fill);
      fill.color = Colors.black;
      canvas.drawCircle(const Offset(7.4, -1.5), 1.0, fill);
    }
    canvas.restore();
  }

  static void _drawHealingPotion(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = const Color(0xFFB08968);
    canvas.drawRect(const Rect.fromLTWH(-2.5, -13, 5, 4), fill);
    fill.color = const Color(0xFF90E0EF);
    canvas.drawRect(const Rect.fromLTWH(-3, -9, 6, 4), fill);

    fill.color = const Color(0xFF2EC4B6);
    canvas.drawCircle(const Offset(0, 3), 9.5, fill);
    canvas.drawCircle(const Offset(0, 3), 9.5, stroke);

    fill.color = Colors.white;
    canvas.drawRect(const Rect.fromLTWH(-1.5, -1, 3, 8), fill);
    canvas.drawRect(const Rect.fromLTWH(-4, 1.5, 8, 3), fill);
  }

  static void _drawWaterskin(Canvas canvas, Paint fill, Paint stroke,
      {required bool full}) {
    fill.color = const Color(0xFF5D3A1A);
    canvas.drawRect(const Rect.fromLTWH(-2.5, -13, 5, 4), fill);

    final RRect pouch = RRect.fromRectAndRadius(
      Rect.fromCenter(
          center: const Offset(0, 2), width: full ? 18 : 14, height: 20),
      const Radius.circular(8),
    );
    fill.color = full ? const Color(0xFF9C6644) : const Color(0xFF6D594A);
    canvas.drawRRect(pouch, fill);
    canvas.drawRRect(pouch, stroke);

    if (full) {
      final Path drop = Path()
        ..moveTo(0, -3)
        ..quadraticBezierTo(5, 3, 0, 7)
        ..quadraticBezierTo(-5, 3, 0, -3)
        ..close();
      fill.color = const Color(0xFF4CC9F0);
      canvas.drawPath(drop, fill);
    }
  }

  static void _drawSword(
    Canvas canvas,
    Paint fill,
    Paint stroke, {
    required Color bladeColor,
    required Color guardColor,
    bool gleaming = false,
  }) {
    canvas.save();
    canvas.rotate(-0.78);
    fill.color = guardColor;
    canvas.drawCircle(const Offset(-12, 0), 2.6, fill);
    fill.color = const Color(0xFF5D3A1A);
    canvas.drawRect(const Rect.fromLTWH(-10, -1.8, 6, 3.6), fill);

    fill.color = guardColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4.5, -6.5, 3.2, 13),
        const Radius.circular(1.5),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-4.5, -6.5, 3.2, 13),
        const Radius.circular(1.5),
      ),
      stroke,
    );

    final Path blade = Path()
      ..moveTo(-1.5, -3.2)
      ..lineTo(10, -2.4)
      ..lineTo(14.5, 0)
      ..lineTo(10, 2.4)
      ..lineTo(-1.5, 3.2)
      ..close();
    fill.color = bladeColor;
    canvas.drawPath(blade, fill);
    canvas.drawPath(blade, stroke);

    if (gleaming) {
      canvas.drawLine(
        const Offset(0, 0),
        const Offset(10, 0),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.2,
      );
    }
    canvas.restore();
  }

  static void _drawBow(
    Canvas canvas,
    Paint fill,
    Paint stroke, {
    required Color limbColor,
    required bool warbow,
  }) {
    canvas.save();
    canvas.rotate(-0.4);
    final Paint limbPaint = Paint()
      ..color = limbColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = warbow ? 3.8 : 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCenter(center: const Offset(-2, 0), width: 15, height: 26),
      -pi * 0.46,
      pi * 0.92,
      false,
      limbPaint,
    );

    canvas.drawLine(
      const Offset(-1, -12.5),
      const Offset(-1, 12.5),
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 1.2,
    );
    canvas.restore();
  }

  static void _drawAxe(
    Canvas canvas,
    Paint fill,
    Paint stroke, {
    required Color headColor,
    required bool doubleBit,
  }) {
    canvas.save();
    canvas.rotate(-0.65);
    fill.color = const Color(0xFF7F4F24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-13, -1.8, 25, 3.6),
        const Radius.circular(1.8),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-13, -1.8, 25, 3.6),
        const Radius.circular(1.8),
      ),
      stroke,
    );

    final Path blade = Path()
      ..moveTo(4, -2)
      ..lineTo(11, -8)
      ..quadraticBezierTo(14, -2, 11, 5)
      ..lineTo(4, 2)
      ..close();
    fill.color = headColor;
    canvas.drawPath(blade, fill);
    canvas.drawPath(blade, stroke);

    if (doubleBit) {
      final Path backBlade = Path()
        ..moveTo(4, -2)
        ..lineTo(9, -7)
        ..lineTo(9, -1)
        ..close();
      canvas.drawPath(backBlade, fill);
      canvas.drawPath(backBlade, stroke);
    }
    canvas.restore();
  }

  static void _drawPickaxe(Canvas canvas, Paint fill, Paint stroke,
      {required Color headColor}) {
    canvas.save();
    canvas.rotate(-0.65);
    fill.color = const Color(0xFF7F4F24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-13, -1.8, 24, 3.6),
        const Radius.circular(1.8),
      ),
      fill,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-13, -1.8, 24, 3.6),
        const Radius.circular(1.8),
      ),
      stroke,
    );

    final Path pick = Path()
      ..moveTo(6, -11)
      ..quadraticBezierTo(12, 0, 6, 11)
      ..lineTo(9.5, 11)
      ..quadraticBezierTo(15.5, 0, 9.5, -11)
      ..close();
    fill.color = headColor;
    canvas.drawPath(pick, fill);
    canvas.drawPath(pick, stroke);
    canvas.restore();
  }

  static void _drawFishingRod(Canvas canvas, Paint fill, Paint stroke) {
    final Paint rodPaint = Paint()
      ..color = const Color(0xFFD4A373)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final Path rod = Path()
      ..moveTo(-11, 11)
      ..quadraticBezierTo(-2, -4, 11, -11);
    canvas.drawPath(rod, rodPaint);

    fill.color = const Color(0xFF90A4AE);
    canvas.drawCircle(const Offset(-6, 6), 2.8, fill);
    canvas.drawCircle(const Offset(-6, 6), 2.8, stroke);

    canvas.drawLine(
      const Offset(11, -11),
      const Offset(11, 5),
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 1.0,
    );
    fill.color = const Color(0xFFE63946);
    canvas.drawCircle(const Offset(11, 6.5), 2.6, fill);
  }

  static void _drawArmor(Canvas canvas, Paint fill, Paint stroke,
      {required bool isPlate}) {
    final Path cuirass = Path()
      ..moveTo(-11, -9)
      ..lineTo(-5, -11)
      ..quadraticBezierTo(0, -7, 5, -11)
      ..lineTo(11, -9)
      ..lineTo(13, -2)
      ..lineTo(9, 1)
      ..lineTo(8, 11)
      ..lineTo(-8, 11)
      ..lineTo(-9, 1)
      ..lineTo(-13, -2)
      ..close();

    fill.color = isPlate ? const Color(0xFF90A4AE) : const Color(0xFF9C6644);
    canvas.drawPath(cuirass, fill);
    canvas.drawPath(cuirass, stroke);

    fill.color = isPlate ? const Color(0xFFF4C96B) : const Color(0xFFD4A373);
    canvas.drawRect(
        Rect.fromCenter(center: const Offset(0, 1), width: 6, height: 8), fill);
  }

  static void _drawWindCharm(Canvas canvas, Paint fill, Paint stroke) {
    canvas.drawCircle(
      const Offset(0, -4),
      7,
      Paint()
        ..color = const Color(0xFFF4C96B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    fill.color = const Color(0xFFFFD166);
    canvas.drawCircle(const Offset(0, 4), 8.5, fill);
    canvas.drawCircle(const Offset(0, 4), 8.5, stroke);

    fill.color = const Color(0xFF4CC9F0);
    canvas.drawCircle(const Offset(0, 4), 4.5, fill);
    fill.color = Colors.white;
    canvas.drawCircle(const Offset(-1.4, 2.6), 1.3, fill);
  }

  static void _drawCampfireKit(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = const Color(0xFF6F4518);
    canvas.drawRect(
        Rect.fromCenter(center: const Offset(0, 7), width: 22, height: 4.5),
        fill);
    canvas.drawRect(
        Rect.fromCenter(center: const Offset(0, 7), width: 22, height: 4.5),
        stroke);

    final Path flame = Path()
      ..moveTo(0, -11)
      ..quadraticBezierTo(9, -1, 6, 6)
      ..lineTo(-6, 6)
      ..quadraticBezierTo(-9, -1, 0, -11)
      ..close();
    fill.color = const Color(0xFFF77F00);
    canvas.drawPath(flame, fill);
    canvas.drawPath(flame, stroke);

    fill.color = const Color(0xFFFFD166);
    canvas.drawCircle(const Offset(0, 2), 3.6, fill);
  }

  static void _drawWorkbenchKit(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = const Color(0xFF7F4F24);
    canvas.drawRect(const Rect.fromLTWH(-10, 0, 4, 11), fill);
    canvas.drawRect(const Rect.fromLTWH(6, 0, 4, 11), fill);

    final RRect top = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-13, -4, 26, 6),
      const Radius.circular(2),
    );
    fill.color = const Color(0xFFA47148);
    canvas.drawRRect(top, fill);
    canvas.drawRRect(top, stroke);

    fill.color = const Color(0xFF495057);
    canvas.drawRect(const Rect.fromLTWH(-7, -9, 9, 5), fill);
    canvas.drawRect(const Rect.fromLTWH(-7, -9, 9, 5), stroke);
  }
}