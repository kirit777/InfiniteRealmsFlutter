import 'dart:math';
import 'package:flame/components.dart';
import '../core/config/game_config.dart';
import '../models/biome_type.dart';
import '../models/dungeon_instance.dart';
import '../models/world_chunk.dart';
import '../models/world_prop.dart';
import '../systems/crafting_system.dart';
import 'world_generator.dart';

class ChunkManager {
  final WorldGenerator generator;
  final Map<ChunkCoord, WorldChunk> _activeChunks = {};

  ChunkCoord? _lastCenterChunk;
  DungeonInstance? activeDungeon;

  ChunkManager(int seed) : generator = WorldGenerator(seed);

  bool get isInDungeon => activeDungeon != null;
  Iterable<WorldChunk> get activeChunks => _activeChunks.values;
  int get loadedChunkCount => activeDungeon != null ? 1 : _activeChunks.length;

  ChunkCoord worldToChunkCoord(Vector2 worldPos) {
    final int cx = (worldPos.x / GameConfig.chunkPixelSize).floor();
    final int cy = (worldPos.y / GameConfig.chunkPixelSize).floor();
    return ChunkCoord(cx, cy);
  }

  void update(double dt, Vector2 playerPos) {
    if (activeDungeon != null) {
      for (final WorldProp prop in activeDungeon!.props) {
        if (prop.hitFlashTimer > 0) {
          prop.hitFlashTimer = max(0.0, prop.hitFlashTimer - dt);
        }
      }
      return;
    }

    updateAround(playerPos);

    for (final WorldChunk chunk in _activeChunks.values) {
      for (final WorldProp prop in chunk.props) {
        if (prop.hitFlashTimer > 0) {
          prop.hitFlashTimer = max(0.0, prop.hitFlashTimer - dt);
        }
        if (prop.trapCooldown > 0) {
          prop.trapCooldown = max(0.0, prop.trapCooldown - dt);
        }
        if (prop.isDestroyed && prop.respawnTimer > 0 && !prop.isPlayerBuilt) {
          prop.respawnTimer -= dt;
          if (prop.respawnTimer <= 0) {
            prop.health = prop.maxHealth;
            prop.respawnTimer = 0.0;
          }
        }
      }
    }
  }

  void updateAround(Vector2 playerPos) {
    if (activeDungeon != null) return;

    final ChunkCoord center = worldToChunkCoord(playerPos);
    if (_lastCenterChunk == center && _activeChunks.isNotEmpty) {
      return;
    }
    _lastCenterChunk = center;

    const int activeR = GameConfig.activeChunkRadius;
    for (int dy = -activeR; dy <= activeR; dy++) {
      for (int dx = -activeR; dx <= activeR; dx++) {
        final ChunkCoord coord = ChunkCoord(center.x + dx, center.y + dy);
        _activeChunks.putIfAbsent(coord, () => generator.generateChunk(coord));
      }
    }

    const int unloadR = GameConfig.unloadChunkRadius;
    final List<ChunkCoord> toRemove = [];
    for (final ChunkCoord coord in _activeChunks.keys) {
      if ((coord.x - center.x).abs() > unloadR ||
          (coord.y - center.y).abs() > unloadR) {
        toRemove.add(coord);
      }
    }
    for (final ChunkCoord coord in toRemove) {
      _activeChunks.remove(coord)?.dispose();
    }
  }

  BiomeType getBiomeAtWorldPos(Vector2 worldPos) {
    if (activeDungeon != null) {
      return BiomeType.snowyMountains;
    }
    final int worldTileX = (worldPos.x / GameConfig.tileSize).floor();
    final int worldTileY = (worldPos.y / GameConfig.tileSize).floor();

    final ChunkCoord coord = worldToChunkCoord(worldPos);
    final WorldChunk? chunk = _activeChunks[coord];
    if (chunk != null) {
      final int localX = worldTileX - coord.x * GameConfig.chunkSize;
      final int localY = worldTileY - coord.y * GameConfig.chunkSize;
      return chunk.getTile(localX, localY);
    }
    return generator.sampleBiomeAtTile(worldTileX, worldTileY);
  }

  bool isNearWater(Vector2 worldPos, {double checkRadius = 54.0}) {
    if (activeDungeon != null) return false;
    final List<Vector2> probes = [
      worldPos,
      Vector2(worldPos.x + checkRadius, worldPos.y),
      Vector2(worldPos.x - checkRadius, worldPos.y),
      Vector2(worldPos.x, worldPos.y + checkRadius),
      Vector2(worldPos.x, worldPos.y - checkRadius),
    ];
    for (final Vector2 pt in probes) {
      final BiomeType b = getBiomeAtWorldPos(pt);
      if (b == BiomeType.shallowWater || b == BiomeType.deepWater) {
        return true;
      }
    }
    return false;
  }

  bool canMoveTo(Vector2 candidatePos, double entityRadius) {
    if (activeDungeon != null) {
      return activeDungeon!.canMoveTo(candidatePos, entityRadius);
    }

    final double r = entityRadius * 0.72;
    final List<Vector2> samplePoints = [
      candidatePos,
      Vector2(candidatePos.x + r, candidatePos.y),
      Vector2(candidatePos.x - r, candidatePos.y),
      Vector2(candidatePos.x, candidatePos.y + r),
      Vector2(candidatePos.x, candidatePos.y - r),
    ];

    for (final Vector2 pt in samplePoints) {
      if (!getBiomeAtWorldPos(pt).isWalkable) {
        return false;
      }
    }

    final ChunkCoord center = worldToChunkCoord(candidatePos);
    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        final WorldChunk? chunk =
            _activeChunks[ChunkCoord(center.x + dx, center.y + dy)];
        if (chunk == null) continue;

        for (final WorldProp prop in chunk.props) {
          if (!prop.isSolid || prop.isDestroyed) continue;
          final double minDist = entityRadius + prop.collisionRadius;
          if (candidatePos.distanceToSquared(prop.position) < minDist * minDist) {
            return false;
          }
        }
      }
    }

    return true;
  }

  Iterable<WorldProp> getNearbyProps(Vector2 worldPos) sync* {
    if (activeDungeon != null) {
      yield* activeDungeon!.props;
      return;
    }
    final ChunkCoord center = worldToChunkCoord(worldPos);
    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        final WorldChunk? chunk =
            _activeChunks[ChunkCoord(center.x + dx, center.y + dy)];
        if (chunk != null) {
          yield* chunk.props;
        }
      }
    }
  }

  WorldProp? findNearestProp(Vector2 worldPos, double maxRange) {
    WorldProp? nearest;
    double bestDistSq = maxRange * maxRange;

    for (final WorldProp prop in getNearbyProps(worldPos)) {
      if (prop.isDestroyed) continue;
      final double dSq = worldPos.distanceToSquared(prop.position);
      if (dSq < bestDistSq) {
        bestDistSq = dSq;
        nearest = prop;
      }
    }
    return nearest;
  }

  WorldProp? findHarvestTargetInArc({
    required Vector2 origin,
    required double facingAngle,
    double maxRange = 64.0,
  }) {
    WorldProp? bestTarget;
    double bestScore = double.infinity;
    final Vector2 forward = Vector2(cos(facingAngle), sin(facingAngle));

    for (final WorldProp prop in getNearbyProps(origin)) {
      if (prop.isDestroyed || !prop.isHarvestable) continue;
      final Vector2 toProp = prop.position - origin;
      final double dist = toProp.length;
      if (dist > maxRange + prop.collisionRadius || dist < 0.001) continue;

      final double dot = forward.dot(toProp / dist);
      if (dot >= 0.25) {
        final double score = dist - dot * 12.0;
        if (score < bestScore) {
          bestScore = score;
          bestTarget = prop;
        }
      }
    }
    return bestTarget;
  }

  bool insertCustomProp(WorldProp prop) {
    if (activeDungeon != null) return false;
    final ChunkCoord coord = worldToChunkCoord(prop.position);
    final WorldChunk? chunk = _activeChunks[coord];
    if (chunk == null) return false;

    chunk.props.add(prop);
    chunk.props.sort((a, b) => a.position.y.compareTo(b.position.y));
    return true;
  }

  WorldProp? placeStationProp({
    required String propTypeString,
    required Vector2 position,
  }) {
    final WorldPropType? propType = propTypeString == 'campfire'
        ? WorldPropType.campfire
        : (propTypeString == 'workbench' ? WorldPropType.workbench : null);
    if (propType == null) return null;

    final WorldProp station = WorldProp(
      id: 'station_${DateTime.now().microsecondsSinceEpoch}',
      type: propType,
      position: position.clone(),
      collisionRadius: 14.0,
      visualRadius: 18.0,
      isSolid: propType == WorldPropType.workbench,
      variantSeed: position.x.toInt() ^ position.y.toInt(),
      maxHealth: 220,
      isPlayerBuilt: true,
    );

    return insertCustomProp(station) ? station : null;
  }

  Set<CraftingStation> getAvailableStations(Vector2 playerPos, {double radius = 115.0}) {
    final Set<CraftingStation> stations = {CraftingStation.hand};
    final double rSq = radius * radius;

    for (final WorldProp prop in getNearbyProps(playerPos)) {
      if (prop.isDestroyed) continue;
      if (playerPos.distanceToSquared(prop.position) <= rSq) {
        if (prop.type == WorldPropType.campfire) {
          stations.add(CraftingStation.campfire);
        } else if (prop.type == WorldPropType.workbench) {
          stations.add(CraftingStation.workbench);
        } else if (prop.type == WorldPropType.furnace) {
          stations.add(CraftingStation.furnace);
          stations.add(CraftingStation.campfire);
        }
      }
    }
    return stations;
  }

  void disposeAll() {
    activeDungeon?.dispose();
    activeDungeon = null;
    for (final WorldChunk chunk in _activeChunks.values) {
      chunk.dispose();
    }
    _activeChunks.clear();
  }
}