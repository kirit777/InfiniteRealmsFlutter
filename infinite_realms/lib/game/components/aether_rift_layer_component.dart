import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/aether_rift.dart';
import '../infinite_realms_game.dart';

class AetherRiftLayerComponent extends Component
    with HasGameReference<InfiniteRealmsGame> {
  final List<AetherRift> rifts;
  double _time = 0.0;

  final Paint _fill = Paint()..style = PaintingStyle.fill;
  final Paint _ringStroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4;
  final Map<String, TextPainter> _labelCache = {};

  AetherRiftLayerComponent(this.rifts) : super(priority: 5);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  TextPainter _getCachedLabel(String text, Color color) {
    final String key = '$text|${color.toARGB32()}';
    return _labelCache.putIfAbsent(key, () {
      return TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 5, offset: Offset(0, 1)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
  }

  @override
  void render(Canvas canvas) {
    final Rect visibleRect = game.camera.visibleWorldRect.inflate(110.0);

    for (final AetherRift rift in rifts) {
      if (rift.isCleared) continue;
      if (!visibleRect.contains(Offset(rift.position.x, rift.position.y))) {
        continue;
      }

      final double x = rift.position.x;
      final double y = rift.position.y;
      final double pulse = sin(_time * 3.6 + rift.animPhase) * 3.5;
      final Color coreColor = rift.isActivated
          ? const Color(0xFFFF4D6D)
          : const Color(0xFFD946EF);
      final Color rimColor = rift.isActivated
          ? const Color(0xFFFFB703)
          : const Color(0xFF38BDF8);

      final double outerR = rift.radius + pulse;

      // Soft Dimensional Aura
      _fill.color = coreColor.withValues(alpha: 0.18);
      canvas.drawCircle(Offset(x, y), outerR, _fill);

      _ringStroke.color = rimColor.withValues(alpha: 0.85);
      canvas.drawCircle(Offset(x, y), outerR, _ringStroke);

      // Orbiting Starlight Energy Motes
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(_time * 1.8);
      for (int i = 0; i < 4; i++) {
        final double angle = i * pi * 0.5;
        final Offset shardPos = Offset(cos(angle) * 23, sin(angle) * 23);
        _fill.color = const Color(0xFFE0F2FE);
        canvas.drawCircle(shardPos, 3.6, _fill);
        _fill.color = rimColor;
        canvas.drawCircle(shardPos, 2.2, _fill);
      }
      canvas.restore();

      // Void Core
      final Rect voidOval = Rect.fromCenter(
        center: Offset(x, y),
        width: 24,
        height: 36 + pulse * 0.5,
      );
      _fill.color = coreColor.withValues(alpha: 0.55);
      canvas.drawOval(voidOval.inflate(4), _fill);

      _fill.color = const Color(0xFF070A12);
      canvas.drawOval(voidOval, _fill);

      _ringStroke.color = const Color(0xFFF0ABFC);
      canvas.drawOval(voidOval, _ringStroke);

      final String label = rift.isActivated
          ? '${rift.name} (Wave ${rift.currentWave}/${rift.maxWaves})'
          : '${rift.name} [Step Inside]';

      final TextPainter tp = _getCachedLabel(label, rimColor);
      tp.paint(canvas, Offset(x - tp.width * 0.5, y - outerR - 16));
    }
  }
}