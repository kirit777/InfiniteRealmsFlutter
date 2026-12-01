import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/projectile.dart';

class ProjectileLayerComponent extends Component {
  final List<ProjectileEntity> projectiles;

  ProjectileLayerComponent(this.projectiles) : super(priority: 11);

  @override
  void render(Canvas canvas) {
    final Paint paint = Paint()..style = PaintingStyle.fill;

    for (final ProjectileEntity proj in projectiles) {
      final double angle = atan2(proj.velocity.y, proj.velocity.x);
      canvas.save();
      canvas.translate(proj.position.x, proj.position.y);
      canvas.rotate(angle);

      if (proj.isArrow) {
        // Wooden Arrow Shaft
        paint.color = const Color(0xFFD4A373);
        canvas.drawRect(const Rect.fromLTWH(-12, -1.4, 22, 2.8), paint);

        // Steel Arrowhead
        paint.color = proj.color;
        final Path tip = Path()
          ..moveTo(14, 0)
          ..lineTo(7, -4.2)
          ..lineTo(7, 4.2)
          ..close();
        canvas.drawPath(tip, paint);

        // Fletching Feathers
        paint.color = Colors.white70;
        canvas.drawRect(const Rect.fromLTWH(-13, -3.2, 5, 1.8), paint);
        canvas.drawRect(const Rect.fromLTWH(-13, 1.4, 5, 1.8), paint);
      } else {
        // Enemy Elemental Orb / Spit
        paint.color = proj.color.withValues(alpha: 0.35);
        canvas.drawCircle(Offset.zero, proj.radius * 1.7, paint);
        paint.color = proj.color;
        canvas.drawCircle(Offset.zero, proj.radius, paint);
      }

      canvas.restore();
    }
  }
}