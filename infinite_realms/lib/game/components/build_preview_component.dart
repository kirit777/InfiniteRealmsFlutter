import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../core/config/game_config.dart';
import '../../systems/building_system.dart';

class BuildPreviewComponent extends Component {
  bool isActive = false;
  BlueprintSpec? selectedSpec;
  PlacementValidation? currentValidation;

  BuildPreviewComponent() : super(priority: 18);

  @override
  void render(Canvas canvas) {
    if (!isActive || selectedSpec == null || currentValidation == null) return;

    final PlacementValidation val = currentValidation!;
    final double spanPx = GameConfig.tileSize * selectedSpec!.tileSpan;
    final Rect footprint = Rect.fromCenter(
      center: Offset(val.snappedPosition.x, val.snappedPosition.y),
      width: spanPx,
      height: spanPx,
    );

    final Color accent =
        val.isValid ? const Color(0xFF2EC4B6) : const Color(0xFFE63946);

    // Translucent Tile Grid Fill
    canvas.drawRRect(
      RRect.fromRectAndRadius(footprint, const Radius.circular(8)),
      Paint()
        ..color = accent.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill,
    );

    // Crisp Blueprint Border
    canvas.drawRRect(
      RRect.fromRectAndRadius(footprint, const Radius.circular(8)),
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Inner Structure Silhouette Circle
    canvas.drawCircle(
      Offset(val.snappedPosition.x, val.snappedPosition.y),
      selectedSpec!.visualRadius * 0.75,
      Paint()..color = accent.withValues(alpha: 0.42),
    );
  }
}