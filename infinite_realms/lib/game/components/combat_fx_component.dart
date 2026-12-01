import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/damage_popup.dart';

class CombatFxComponent extends Component {
  final List<DamagePopup> popups;

  CombatFxComponent(this.popups) : super(priority: 25);

  @override
  void render(Canvas canvas) {
    for (final DamagePopup p in popups) {
      final double progress = (p.age / p.lifespan).clamp(0.0, 1.0);
      final double alpha = (1.0 - progress * progress).clamp(0.0, 1.0);

      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: p.text,
          style: TextStyle(
            color: p.color.withValues(alpha: alpha),
            fontSize: p.isCritical ? 15.5 : 12.5,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: alpha),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(
        canvas,
        Offset(p.position.x - tp.width * 0.5, p.position.y - tp.height * 0.5),
      );
    }
  }
}