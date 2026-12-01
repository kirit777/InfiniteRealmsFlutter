import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../core/config/item_catalog.dart';
import '../../models/item_model.dart';
import '../../models/loot_drop.dart';
import '../../ui/widgets/item_artwork_widget.dart';

class LootLayerComponent extends Component {
  final List<LootDrop> drops;

  LootLayerComponent(this.drops) : super(priority: 6);

  @override
  void render(Canvas canvas) {
    final Paint fill = Paint()..style = PaintingStyle.fill;

    for (final LootDrop drop in drops) {
      final ItemDefinition def = ItemCatalog.get(drop.itemId);
      final double bob = sin(drop.age * 4.5) * 2.5;
      final double x = drop.position.x;
      final double y = drop.position.y - drop.zHeight + bob;

      final double shadowScale = (1.0 - (drop.zHeight / 90.0)).clamp(0.45, 1.0);
      fill.color = Colors.black.withValues(alpha: 0.32 * shadowScale);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, drop.position.y + 8),
          width: 20 * shadowScale,
          height: 8.5 * shadowScale,
        ),
        fill,
      );

      // Rarity Halo Ring
      fill.color = def.rarity.color.withValues(alpha: 0.25);
      canvas.drawCircle(Offset(x, y), 15.0, fill);

      // Dark Medallion Plate
      fill.color = const Color(0xFF0F172A);
      canvas.drawCircle(Offset(x, y), 11.5, fill);

      canvas.drawCircle(
        Offset(x, y),
        11.5,
        Paint()
          ..color = def.rarity.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );

      // Render Exact Item Artwork Inside Drop Medallion
      ItemArtworkPainter.paintItem(
        canvas,
        Rect.fromCenter(center: Offset(x, y), width: 17, height: 17),
        drop.itemId,
      );
    }
  }
}