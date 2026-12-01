import 'dart:ui' as ui;
import 'package:flame/components.dart';
import '../core/config/game_config.dart';
import 'enemy_model.dart';
import 'world_prop.dart';

class DungeonInstance {
  final String dungeonId;
  final String title;
  final int gridSize; // e.g., 32x32 tiles
  final List<List<bool>> walkableGrid; // [y][x]
  final Vector2 spawnPosition;
  final Vector2 exitPosition;
  final Vector2 returnOverworldPosition;
  final List<WorldProp> props;
  final List<EnemyEntity> enemies;
  ui.Picture? cachedFloorPicture;

  DungeonInstance({
    required this.dungeonId,
    required this.title,
    required this.gridSize,
    required this.walkableGrid,
    required this.spawnPosition,
    required this.exitPosition,
    required this.returnOverworldPosition,
    required this.props,
    required this.enemies,
    this.cachedFloorPicture,
  });

  bool isTileWalkable(int tx, int ty) {
    if (tx < 1 || ty < 1 || tx >= gridSize - 1 || ty >= gridSize - 1) {
      return false;
    }
    return walkableGrid[ty][tx];
  }

  bool canMoveTo(Vector2 candidatePos, double entityRadius) {
    final double r = entityRadius * 0.72;
    final List<Vector2> probes = [
      candidatePos,
      Vector2(candidatePos.x + r, candidatePos.y),
      Vector2(candidatePos.x - r, candidatePos.y),
      Vector2(candidatePos.x, candidatePos.y + r),
      Vector2(candidatePos.x, candidatePos.y - r),
    ];

    for (final Vector2 pt in probes) {
      final int tx = (pt.x / GameConfig.tileSize).floor();
      final int ty = (pt.y / GameConfig.tileSize).floor();
      if (!isTileWalkable(tx, ty)) return false;
    }

    for (final WorldProp prop in props) {
      if (!prop.isSolid || prop.isDestroyed) continue;
      final double minDist = entityRadius + prop.collisionRadius;
      if (candidatePos.distanceToSquared(prop.position) < minDist * minDist) {
        return false;
      }
    }

    return true;
  }

  void dispose() {
    cachedFloorPicture?.dispose();
    cachedFloorPicture = null;
  }
}