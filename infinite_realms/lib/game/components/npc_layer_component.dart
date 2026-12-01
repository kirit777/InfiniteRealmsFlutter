import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/npc_model.dart';

class NpcLayerComponent extends Component {
  final List<NpcEntity> npcs;
  double _time = 0.0;

  NpcLayerComponent(this.npcs) : super(priority: 9);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    final Paint fill = Paint()..style = PaintingStyle.fill;
    final Paint outline = Paint()
      ..color = const Color(0xFF0D1117)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    for (final NpcEntity npc in npcs) {
      final double x = npc.position.x;
      final double y = npc.position.y;
      final double bob = sin(_time * 2.8 + npc.animPhase) * 1.4;

      // Ground shadow
      fill.color = Colors.black.withValues(alpha: 0.30);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y + 15), width: 26, height: 10),
        fill,
      );

      // Friendly Emerald Halo Ring
      canvas.drawCircle(
        Offset(x, y + 12),
        17,
        Paint()
          ..color = const Color(0xFF2EC4B6).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );

      canvas.save();
      canvas.translate(x, y + bob);

      // Robe / Cloak
      final RRect robe = RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 3), width: 22, height: 21),
        const Radius.circular(7),
      );
      fill.color = npc.cloakColor;
      canvas.drawRRect(robe, fill);
      canvas.drawRRect(robe, outline);

      // Gold Sash
      fill.color = npc.accentColor;
      canvas.drawRect(
          Rect.fromCenter(center: const Offset(0, 4), width: 20, height: 3.5),
          fill);

      // Head & Hood/Hat
      fill.color = const Color(0xFFF6C69B);
      canvas.drawCircle(const Offset(0, -10), 8.5, fill);
      canvas.drawCircle(const Offset(0, -10), 8.5, outline);

      if (npc.role == NpcRole.wanderingMerchant) {
        // Wide-Brimmed Merchant Traveler Hat
        fill.color = const Color(0xFF7F4F24);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -15), width: 26, height: 7),
          fill,
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -15), width: 26, height: 7),
          outline,
        );
      } else {
        // Elder / Ranger Hood
        fill.color = npc.cloakColor;
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -11), width: 18, height: 17),
          pi,
          pi,
          true,
          fill,
        );
      }

      // Friendly Eyes
      fill.color = const Color(0xFF111827);
      canvas.drawCircle(const Offset(-2.6, -9.5), 1.4, fill);
      canvas.drawCircle(const Offset(2.6, -9.5), 1.4, fill);

      // Lantern / Staff
      fill.color = const Color(0xFF6F4518);
      canvas.drawRect(const Rect.fromLTWH(12, -12, 2.8, 25), fill);
      fill.color = npc.accentColor;
      canvas.drawCircle(const Offset(13.4, -13), 4.0, fill);

      canvas.restore();

      // Floating Role Tag & Nameplate
      final String badge =
          npc.role == NpcRole.wanderingMerchant ? 'SHOP' : 'QUEST';
      _drawLabel(
        canvas,
        '$badge • ${npc.name}',
        Offset(x, y - 28),
        color: npc.accentColor,
      );
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset center,
      {required Color color}) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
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