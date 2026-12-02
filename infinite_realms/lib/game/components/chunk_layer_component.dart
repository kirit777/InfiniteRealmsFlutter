import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../assets/game_sprite_bank.dart';
import '../../core/config/game_config.dart';
import '../../models/world_chunk.dart';
import '../../models/world_prop.dart';
import '../../world/chunk_manager.dart';
import '../infinite_realms_game.dart';

class ChunkLayerComponent extends Component
    with HasGameReference<InfiniteRealmsGame> {
  final ChunkManager chunkManager;
  double _animTime = 0.0;

  final Paint _shadowPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.30)
    ..style = PaintingStyle.fill;
  final Paint _spritePaint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _barBgPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.72);
  final Paint _barFillPaint = Paint()..color = const Color(0xFFF4C96B);

  ChunkLayerComponent(this.chunkManager);

  String _spriteKeyForProp(WorldProp prop) {
    switch (prop.type) {
      case WorldPropType.oakTree:
        return 'prop_oak_tree';
      case WorldPropType.pineTree:
        return 'prop_pine_tree';
      case WorldPropType.palmTree:
        return 'prop_palm_tree';
      case WorldPropType.swampTree:
        return 'prop_swamp_tree';
      case WorldPropType.cactus:
        return 'prop_cactus';
      case WorldPropType.berryBush:
        return 'prop_berry_bush';
      case WorldPropType.stoneBoulder:
        return 'prop_stone_boulder';
      case WorldPropType.ironVein:
        return 'prop_iron_vein';
      case WorldPropType.goldVein:
        return 'prop_gold_vein';
      case WorldPropType.treasureChest:
        return prop.isOpened
            ? 'prop_treasure_chest_open'
            : 'prop_treasure_chest_closed';
      case WorldPropType.storageChest:
        return 'build_storage_chest';
      case WorldPropType.ancientPillar:
        return 'prop_runic_monolith';
      case WorldPropType.caveEntrance:
        return 'prop_cave_entrance';
      case WorldPropType.dungeonExit:
        return 'prop_dungeon_ladder';
      case WorldPropType.campfire:
        return 'build_campfire';
      case WorldPropType.workbench:
        return 'build_workbench';
      case WorldPropType.furnace:
        return 'build_furnace';
      case WorldPropType.woodenWall:
        return 'build_wooden_wall';
      case WorldPropType.stoneWall:
        return 'build_stone_wall';
      case WorldPropType.woodenDoor:
        return prop.isDoorOpen
            ? 'build_wooden_door_open'
            : 'build_wooden_door_closed';
      case WorldPropType.spikeTrap:
        return 'build_spike_trap';
      case WorldPropType.timberHouse:
        return 'build_timber_cabin';
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _animTime += dt;
  }

  @override
  void render(Canvas canvas) {
    final Rect visibleRect = game.camera.visibleWorldRect.inflate(96.0);
    const double chunkSpan = GameConfig.chunkPixelSize;

    if (chunkManager.activeDungeon != null) {
      final dungeon = chunkManager.activeDungeon!;
      if (dungeon.cachedFloorPicture != null) {
        canvas.drawPicture(dungeon.cachedFloorPicture!);
      }
      for (final WorldProp prop in dungeon.props) {
        if (prop.isDestroyed) continue;
        if (!visibleRect.contains(Offset(prop.position.x, prop.position.y))) {
          continue;
        }
        _renderProp(canvas, prop);
      }
      return;
    }

    for (final WorldChunk chunk in chunkManager.activeChunks) {
      if (chunk.cachedTerrainPicture == null) continue;
      final Rect chunkRect = Rect.fromLTWH(
        chunk.worldLeft,
        chunk.worldTop,
        chunkSpan,
        chunkSpan,
      );
      if (!visibleRect.overlaps(chunkRect)) continue;

      canvas.save();
      canvas.translate(chunk.worldLeft, chunk.worldTop);
      canvas.drawPicture(chunk.cachedTerrainPicture!);
      canvas.restore();
    }

    for (final WorldChunk chunk in chunkManager.activeChunks) {
      final Rect chunkRect = Rect.fromLTWH(
        chunk.worldLeft - 64.0,
        chunk.worldTop - 64.0,
        chunkSpan + 128.0,
        chunkSpan + 128.0,
      );
      if (!visibleRect.overlaps(chunkRect)) continue;

      for (final WorldProp prop in chunk.props) {
        if (prop.isDestroyed) continue;
        if (!visibleRect.contains(Offset(prop.position.x, prop.position.y))) {
          continue;
        }
        _renderProp(canvas, prop);
      }
    }
  }

  void _renderProp(Canvas canvas, WorldProp prop) {
    final double shake = prop.hitFlashTimer > 0
        ? sin(prop.hitFlashTimer * 65.0) * 3.5
        : 0.0;
    final double x = prop.position.x + shake;
    final double y = prop.position.y;
    final double r = prop.visualRadius;

    // Warm flickering firelight pool on the ground for fire structures
    if (prop.type == WorldPropType.campfire ||
        prop.type == WorldPropType.furnace) {
      final double flicker = sin(_animTime * 13.0 + x * 0.1) * 4.0;
      final double glowRadius =
          (prop.type == WorldPropType.campfire ? 62.0 : 48.0) + flicker;
      canvas.drawCircle(
        Offset(x, y),
        glowRadius,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(x, y),
            glowRadius,
            [
              const Color(0xFFFFD166).withValues(alpha: 0.34),
              const Color(0xFFF77F00).withValues(alpha: 0.14),
              Colors.transparent,
            ],
            const [0.0, 0.55, 1.0],
          ),
      );
    }

    // Ground Contact Shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x + 2, y + r * 0.56),
        width: r * 1.9,
        height: r * 0.86,
      ),
      _shadowPaint,
    );

    final ui.Image? sprite =
        GameSpriteBank.instance.getSprite(_spriteKeyForProp(prop));
    if (sprite != null) {
      final double drawSize = prop.type == WorldPropType.timberHouse
          ? 88.0
          : (prop.isWoodNode ? r * 2.55 : r * 2.20);
      final double windSway = prop.isWoodNode
          ? sin(_animTime * 1.7 + prop.variantSeed) * 1.1
          : 0.0;
      final Rect src = Rect.fromLTWH(
        0,
        0,
        sprite.width.toDouble(),
        sprite.height.toDouble(),
      );
      final Rect dst = Rect.fromCenter(
        center: Offset(x + windSway, prop.isWoodNode ? y - r * 0.32 : y),
        width: drawSize,
        height: drawSize,
      );
      canvas.drawImageRect(sprite, src, dst, _spritePaint);
    }

    if (prop.isHarvestable && prop.health < prop.maxHealth) {
      const double barW = 32.0;
      const double barH = 4.5;
      final double ratio = (prop.health / prop.maxHealth).clamp(0.0, 1.0);
      final Rect bgRect = Rect.fromCenter(
        center: Offset(x, y - r - 12),
        width: barW,
        height: barH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bgRect, const Radius.circular(2)),
        _barBgPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bgRect.left, bgRect.top, barW * ratio, barH),
          const Radius.circular(2),
        ),
        _barFillPaint,
      );
    }
  }
}