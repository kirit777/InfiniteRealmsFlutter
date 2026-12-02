import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../assets/game_sprite_bank.dart';
import '../../models/aether_rift.dart';
import '../infinite_realms_game.dart';

class AetherRiftLayerComponent extends Component
    with HasGameReference<InfiniteRealmsGame> {
  final List<AetherRift> rifts;
  double _time = 0.0;

  final Paint _spritePaint = Paint()..filterQuality = FilterQuality.medium;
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
      final double pulse = sin(_time * 3.6 + rift.animPhase) * 4.0;
      final double drawSize = (rift.radius * 2.2) + pulse;

      final String spriteKey =
          rift.isActivated ? 'fx_aether_rift_active' : 'fx_aether_rift';
      final ui.Image? sprite = GameSpriteBank.instance.getSprite(spriteKey);

      if (sprite != null) {
        final Rect src = Rect.fromLTWH(
          0,
          0,
          sprite.width.toDouble(),
          sprite.height.toDouble(),
        );
        final Rect dst = Rect.fromCenter(
          center: Offset(x, y),
          width: drawSize,
          height: drawSize,
        );
        canvas.drawImageRect(sprite, src, dst, _spritePaint);
      }

      final Color rimColor = rift.isActivated
          ? const Color(0xFFFFB703)
          : const Color(0xFF38BDF8);

      final String label = rift.isActivated
          ? '${rift.name} (Wave ${rift.currentWave}/${rift.maxWaves})'
          : '${rift.name} [Step Inside]';

      final TextPainter tp = _getCachedLabel(label, rimColor);
      tp.paint(
        canvas,
        Offset(x - tp.width * 0.5, y - (rift.radius + pulse * 0.5) - 16),
      );
    }
  }
}