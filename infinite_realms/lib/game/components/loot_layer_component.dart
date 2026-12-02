import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../assets/game_sprite_bank.dart';
import '../../core/config/item_catalog.dart';
import '../../models/loot_drop.dart';
import '../../ui/widgets/item_artwork_widget.dart';
import '../infinite_realms_game.dart';

class LootLayerComponent extends Component
    with HasGameReference<InfiniteRealmsGame> {
  final List<LootDrop> lootDrops;
  double _time = 0.0;

  final Paint _shadowPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.35);
  final Paint _glowPaint = Paint()..style = PaintingStyle.fill;
  final Paint _spritePaint = Paint()..filterQuality = FilterQuality.medium;

  LootLayerComponent(this.lootDrops) : super(priority: 8);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    final Rect visibleRect = game.camera.visibleWorldRect.inflate(64.0);

    for (final LootDrop drop in lootDrops) {
      if (!visibleRect.contains(Offset(drop.position.x, drop.position.y))) {
        continue;
      }

      final double x = drop.position.x;
      final double y = drop.position.y;
      final double bob = sin(_time * 4.5 + drop.age * 3.0) * 2.5;
      final Color itemColor = ItemCatalog.get(drop.itemId).iconColor;

      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y + 9), width: 18, height: 8),
        _shadowPaint,
      );

      _glowPaint.color = itemColor.withValues(alpha: 0.28);
      canvas.drawCircle(Offset(x, y + bob), 13.0, _glowPaint);

      final Rect dst = Rect.fromCenter(
        center: Offset(x, y + bob),
        width: 22.0,
        height: 22.0,
      );

      final ui.Image? sprite =
          GameSpriteBank.instance.getSprite('item_${drop.itemId}');
      if (sprite != null) {
        final Rect src = Rect.fromLTWH(
          0,
          0,
          sprite.width.toDouble(),
          sprite.height.toDouble(),
        );
        canvas.drawImageRect(sprite, src, dst, _spritePaint);
      } else {
        ItemArtworkPainter.paintItem(canvas, dst, drop.itemId);
      }
    }
  }
}