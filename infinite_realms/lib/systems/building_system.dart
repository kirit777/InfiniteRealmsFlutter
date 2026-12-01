import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../core/config/game_config.dart';
import '../models/biome_type.dart';
import '../models/item_model.dart';
import '../models/world_prop.dart';
import '../world/chunk_manager.dart';
import 'inventory_manager.dart';

enum BuildableType {
  campfire,
  workbench,
  furnace,
  storageChest,
  woodenWall,
  stoneWall,
  woodenDoor,
  timberHouse,
  spikeTrap,
}

class BlueprintSpec {
  final BuildableType type;
  final WorldPropType propType;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final Map<String, int> cost;
  final double collisionRadius;
  final double visualRadius;
  final bool isSolid;
  final double maxHealth;
  final int tileSpan; // 1 = 1x1 tile, 2 = 2x2 tiles

  const BlueprintSpec({
    required this.type,
    required this.propType,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.cost,
    required this.collisionRadius,
    required this.visualRadius,
    required this.isSolid,
    required this.maxHealth,
    this.tileSpan = 1,
  });
}

class PlacementValidation {
  final bool isValid;
  final Vector2 snappedPosition;
  final String? blockedReason;

  const PlacementValidation({
    required this.isValid,
    required this.snappedPosition,
    this.blockedReason,
  });
}

class BuildingSystem {
  BuildingSystem._();

  static const List<BlueprintSpec> blueprints = [
    BlueprintSpec(
      type: BuildableType.campfire,
      propType: WorldPropType.campfire,
      name: 'Campfire',
      description: 'Cooks food, smelts basic ore, and gently warms nearby adventurers.',
      icon: Icons.local_fire_department,
      color: Color(0xFFF77F00),
      cost: {'wood': 3, 'stone': 2},
      collisionRadius: 14.0,
      visualRadius: 18.0,
      isSolid: false,
      maxHealth: 150,
    ),
    BlueprintSpec(
      type: BuildableType.workbench,
      propType: WorldPropType.workbench,
      name: 'Workbench',
      description: 'Unlocks forging of iron weapons, warbows, fishing rods, and armor.',
      icon: Icons.handyman,
      color: Color(0xFFE0B463),
      cost: {'wood': 6, 'stone': 3},
      collisionRadius: 16.0,
      visualRadius: 20.0,
      isSolid: true,
      maxHealth: 220,
    ),
    BlueprintSpec(
      type: BuildableType.furnace,
      propType: WorldPropType.furnace,
      name: 'Stone Furnace',
      description: 'High-heat masonry kiln for smelting iron, gold, and tempered steel.',
      icon: Icons.fireplace,
      color: Color(0xFFFF6B35),
      cost: {'stone': 8, 'wood': 3},
      collisionRadius: 17.0,
      visualRadius: 21.0,
      isSolid: true,
      maxHealth: 280,
    ),
    BlueprintSpec(
      type: BuildableType.storageChest,
      propType: WorldPropType.storageChest,
      name: 'Storage Chest',
      description: '16-slot reinforced chest for storing spare gear, ores, and provisions.',
      icon: Icons.inventory_2,
      color: Color(0xFFD4A373),
      cost: {'wood': 6, 'stone': 2},
      collisionRadius: 15.0,
      visualRadius: 18.0,
      isSolid: true,
      maxHealth: 200,
    ),
    BlueprintSpec(
      type: BuildableType.woodenWall,
      propType: WorldPropType.woodenWall,
      name: 'Timber Wall',
      description: 'Sturdy log palisade that blocks hostiles and secures your camp.',
      icon: Icons.fence,
      color: Color(0xFFA47148),
      cost: {'wood': 3},
      collisionRadius: 21.0,
      visualRadius: 24.0,
      isSolid: true,
      maxHealth: 180,
    ),
    BlueprintSpec(
      type: BuildableType.stoneWall,
      propType: WorldPropType.stoneWall,
      name: 'Stone Wall',
      description: 'Heavy granite rampart built to withstand boss and siege assaults.',
      icon: Icons.account_balance,
      color: Color(0xFF90A4AE),
      cost: {'stone': 4},
      collisionRadius: 21.0,
      visualRadius: 24.0,
      isSolid: true,
      maxHealth: 360,
    ),
    BlueprintSpec(
      type: BuildableType.woodenDoor,
      propType: WorldPropType.woodenDoor,
      name: 'Timber Gate',
      description: 'Interactive swinging door. Walk up and tap Interact (E) to open or lock.',
      icon: Icons.door_front_door,
      color: Color(0xFFC68B59),
      cost: {'wood': 4, 'fiber': 2},
      collisionRadius: 20.0,
      visualRadius: 24.0,
      isSolid: true,
      maxHealth: 160,
    ),
    BlueprintSpec(
      type: BuildableType.spikeTrap,
      propType: WorldPropType.spikeTrap,
      name: 'Spike Trap',
      description: 'Passable floor defense that pierces and slows enemies crossing it.',
      icon: Icons.warning_amber,
      color: Color(0xFFE63946),
      cost: {'wood': 3, 'stone': 2},
      collisionRadius: 16.0,
      visualRadius: 20.0,
      isSolid: false,
      maxHealth: 140,
    ),
    BlueprintSpec(
      type: BuildableType.timberHouse,
      propType: WorldPropType.timberHouse,
      name: 'Timber Cabin',
      description: '2x2 homestead shelter. Interact (E) to rest until dawn & restore full HP.',
      icon: Icons.cabin,
      color: Color(0xFFF4C96B),
      cost: {'wood': 12, 'stone': 6, 'fiber': 4},
      collisionRadius: 36.0,
      visualRadius: 44.0,
      isSolid: true,
      maxHealth: 500,
      tileSpan: 2,
    ),
  ];

  static BlueprintSpec getSpec(BuildableType type) {
    return blueprints.firstWhere((b) => b.type == type);
  }

  static bool canAfford(BlueprintSpec spec, InventoryManager inventory) {
    for (final MapEntry<String, int> entry in spec.cost.entries) {
      if (inventory.countOf(entry.key) < entry.value) {
        return false;
      }
    }
    return true;
  }

  static Vector2 computeSnappedTarget({
    required Vector2 playerPos,
    required double facingAngle,
    required int tileSpan,
  }) {
    final double reach = tileSpan == 2 ? 78.0 : 58.0;
    final Vector2 raw =
        playerPos + Vector2(cos(facingAngle), sin(facingAngle)) * reach;
    const double ts = GameConfig.tileSize;

    if (tileSpan == 2) {
      final double gx = (raw.x / ts).round() * ts;
      final double gy = (raw.y / ts).round() * ts;
      return Vector2(gx, gy);
    }

    final int tx = (raw.x / ts).floor();
    final int ty = (raw.y / ts).floor();
    return Vector2((tx + 0.5) * ts, (ty + 0.5) * ts);
  }

  static PlacementValidation validatePlacement({
    required BlueprintSpec spec,
    required Vector2 playerPos,
    required double facingAngle,
    required ChunkManager chunkManager,
    required InventoryManager inventory,
    required bool inDungeon,
  }) {
    final Vector2 snapped = computeSnappedTarget(
      playerPos: playerPos,
      facingAngle: facingAngle,
      tileSpan: spec.tileSpan,
    );

    if (inDungeon) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason: 'Cannot build structures inside subterranean caverns',
      );
    }

    if (!canAfford(spec, inventory)) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason: 'Insufficient building materials',
      );
    }

    // Check terrain walkability (cannot build on deep water)
    final BiomeType biome = chunkManager.getBiomeAtWorldPos(snapped);
    if (!biome.isWalkable || biome == BiomeType.shallowWater) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason: 'Cannot build on water',
      );
    }

    // Prevent trapping player inside a solid structure
    if (spec.isSolid &&
        snapped.distanceTo(playerPos) <
            spec.collisionRadius + GameConfig.playerRadius + 4.0) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason: 'Too close to player',
      );
    }

    // Check overlap against existing props and placed structures
    final WorldProp? existing =
        chunkManager.findNearestProp(snapped, spec.collisionRadius + 16.0);
    if (existing != null && !existing.isDestroyed) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason: 'Space obstructed by ${existing.displayName}',
      );
    }

    return PlacementValidation(
      isValid: true,
      snappedPosition: snapped,
    );
  }

  static WorldProp? buildStructure({
    required BlueprintSpec spec,
    required Vector2 snappedPosition,
    required ChunkManager chunkManager,
    required InventoryManager inventory,
  }) {
    if (!canAfford(spec, inventory)) return null;

    for (final MapEntry<String, int> entry in spec.cost.entries) {
      inventory.removeItem(entry.key, entry.value);
    }

    final WorldProp built = WorldProp(
      id: 'built_${spec.type.name}_${DateTime.now().microsecondsSinceEpoch}',
      type: spec.propType,
      position: snappedPosition.clone(),
      collisionRadius: spec.collisionRadius,
      visualRadius: spec.visualRadius,
      isSolid: spec.isSolid,
      variantSeed: snappedPosition.x.toInt() ^ snappedPosition.y.toInt(),
      maxHealth: spec.maxHealth,
      isPlayerBuilt: true,
      chestSlots: spec.propType == WorldPropType.storageChest
          ? List<InventoryItem?>.filled(16, null)
          : null,
    );

    final bool inserted = chunkManager.insertCustomProp(built);
    return inserted ? built : null;
  }
}