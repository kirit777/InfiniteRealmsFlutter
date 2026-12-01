import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../core/config/game_config.dart';
import '../models/dungeon_instance.dart';
import '../models/enemy_model.dart';
import '../models/world_prop.dart';

class DungeonGenerator {
  DungeonGenerator._();

  static const List<String> _cavernNames = [
    'Obsidian Depths',
    'Echoing Crystal Vault',
    'Sunken Grotto of Ash',
    'Glimmerstone Cavern',
    'Forgotten Dwarven Mine',
  ];

  static DungeonInstance generate({
    required int worldSeed,
    required String entranceId,
    required Vector2 returnOverworldPos,
    required int playerLevel,
  }) {
    final int caveSeed = worldSeed ^ entranceId.hashCode;
    final Random rng = Random(caveSeed);
    const int size = 30;
    const double ts = GameConfig.tileSize;

    // 1. Initialize solid stone grid
    final List<List<bool>> walkable =
        List.generate(size, (_) => List<bool>.filled(size, false));

    // Carve 4 connected subterranean chambers
    final List<Point<int>> roomCenters = [
      const Point<int>(6, 6),
      Point<int>(14 + rng.nextInt(3), 7 + rng.nextInt(3)),
      Point<int>(8 + rng.nextInt(4), 17 + rng.nextInt(3)),
      const Point<int>(22, 22), // Boss Chamber
    ];

    for (int i = 0; i < roomCenters.length; i++) {
      final Point<int> c = roomCenters[i];
      final int radius = i == roomCenters.length - 1 ? 4 : 3;
      for (int dy = -radius; dy <= radius; dy++) {
        for (int dx = -radius; dx <= radius; dx++) {
          final int tx = c.x + dx;
          final int ty = c.y + dy;
          if (tx > 1 && ty > 1 && tx < size - 2 && ty < size - 2) {
            walkable[ty][tx] = true;
          }
        }
      }
    }

    // Carve wide 3-tile corridors connecting consecutive rooms
    for (int i = 0; i < roomCenters.length - 1; i++) {
      final Point<int> a = roomCenters[i];
      final Point<int> b = roomCenters[i + 1];
      int cx = a.x;
      int cy = a.y;

      while (cx != b.x) {
        _carveBrush(walkable, cx, cy, size);
        cx += cx < b.x ? 1 : -1;
      }
      while (cy != b.y) {
        _carveBrush(walkable, cx, cy, size);
        cy += cy < b.y ? 1 : -1;
      }
    }

    final Vector2 spawnPos =
        Vector2((roomCenters.first.x + 0.5) * ts, (roomCenters.first.y + 1.2) * ts);
    final Vector2 exitPos =
        Vector2((roomCenters.first.x + 0.5) * ts, (roomCenters.first.y - 0.8) * ts);

    // 2. Populate Ore Veins, Dungeon Chests & Exit Portal
    final List<WorldProp> props = [
      WorldProp(
        id: '${entranceId}_exit',
        type: WorldPropType.dungeonExit,
        position: exitPos,
        collisionRadius: 18.0,
        visualRadius: 22.0,
        isSolid: false,
        variantSeed: caveSeed,
        maxHealth: 999,
      ),
    ];

    for (int i = 1; i < roomCenters.length; i++) {
      final Point<int> c = roomCenters[i];
      // Rich Iron & Gold Ore Veins
      props.add(
        WorldProp(
          id: '${entranceId}_ore_$i',
          type: i == roomCenters.length - 1
              ? WorldPropType.goldVein
              : WorldPropType.ironVein,
          position: Vector2((c.x - 1.5) * ts, (c.y - 1.5) * ts),
          collisionRadius: 16.0,
          visualRadius: 20.0,
          isSolid: true,
          variantSeed: caveSeed + i * 17,
          maxHealth: 100,
        ),
      );

      // Treasure Chest in side & boss rooms
      if (i >= 2) {
        props.add(
          WorldProp(
            id: '${entranceId}_chest_$i',
            type: WorldPropType.treasureChest,
            position: Vector2((c.x + 1.8) * ts, (c.y - 1.4) * ts),
            collisionRadius: 14.0,
            visualRadius: 16.0,
            isSolid: true,
            variantSeed: caveSeed + i * 31,
            maxHealth: 999,
          ),
        );
      }
    }

    // 3. Populate Subterranean Enemies & Boss
    final double scale = 1.0 + (playerLevel - 1) * 0.14;
    final List<EnemyEntity> enemies = [];

    for (int i = 1; i < roomCenters.length - 1; i++) {
      final Point<int> c = roomCenters[i];
      final Vector2 pos = Vector2((c.x + 0.5) * ts, (c.y + 0.5) * ts);
      enemies.add(
        EnemyEntity(
          id: '${entranceId}_mob_$i',
          species: EnemySpecies.frostTroll,
          name: 'Obsidian Cavern Golem',
          personality: EnemyPersonality.territorial,
          isBoss: false,
          isRanged: false,
          nocturnalSleeper: false,
          position: pos,
          patrolWaypoints: [pos + Vector2(65, 0), pos + Vector2(-65, 0)],
          radius: 17.0,
          maxHealth: 78 * scale,
          attackDamage: 15 * scale,
          armor: 8,
          moveSpeed: 108,
          visionRange: 230,
          hearingRange: 250,
          attackRange: 42,
          primaryColor: const Color(0xFF334155),
          accentColor: const Color(0xFF38BDF8),
          xpReward: 45,
          goldReward: 22,
          lootTable: {'iron_ore': 2, 'stone': 2},
        ),
      );
    }

    // Final Chamber Boss
    final Point<int> bossRoom = roomCenters.last;
    final Vector2 bossPos =
        Vector2((bossRoom.x + 0.5) * ts, (bossRoom.y + 0.5) * ts);
    enemies.add(
      EnemyEntity(
        id: '${entranceId}_boss',
        species: EnemySpecies.frostYetiBoss,
        name: 'Ignis, Magma Core Warden',
        personality: EnemyPersonality.apexBoss,
        isBoss: true,
        isRanged: true,
        nocturnalSleeper: false,
        position: bossPos,
        patrolWaypoints: [bossPos + Vector2(80, 0), bossPos + Vector2(-80, 0)],
        radius: 25.0,
        maxHealth: 240 * scale,
        attackDamage: 22 * scale,
        armor: 14,
        moveSpeed: 96,
        visionRange: 280,
        hearingRange: 300,
        attackRange: 210,
        primaryColor: const Color(0xFF9A3412),
        accentColor: const Color(0xFFFB923C),
        xpReward: 160,
        goldReward: 95,
        lootTable: {'gold_ingot': 2, 'iron_ingot': 2, 'healing_salve': 2},
      ),
    );

    final ui.Picture picture = _bakeDungeonFloor(walkable, size, rng);
    final String title = _cavernNames[caveSeed.abs() % _cavernNames.length];

    return DungeonInstance(
      dungeonId: entranceId,
      title: title,
      gridSize: size,
      walkableGrid: walkable,
      spawnPosition: spawnPos,
      exitPosition: exitPos,
      returnOverworldPosition: returnOverworldPos,
      props: props,
      enemies: enemies,
      cachedFloorPicture: picture,
    );
  }

  static void _carveBrush(List<List<bool>> grid, int cx, int cy, int size) {
    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        final int tx = cx + dx;
        final int ty = cy + dy;
        if (tx > 1 && ty > 1 && tx < size - 2 && ty < size - 2) {
          grid[ty][tx] = true;
        }
      }
    }
  }

  static ui.Picture _bakeDungeonFloor(
    List<List<bool>> walkable,
    int size,
    Random rng,
  ) {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    final Paint paint = Paint()..style = PaintingStyle.fill;
    const double ts = GameConfig.tileSize;

    for (int y = 0; y < size; y++) {
      for (int x = 0; x < size; x++) {
        final Rect rect = Rect.fromLTWH(x * ts, y * ts, ts + 0.6, ts + 0.6);
        if (walkable[y][x]) {
          paint.color = rng.nextBool()
              ? const Color(0xFF252A38)
              : const Color(0xFF2D3343);
          canvas.drawRect(rect, paint);

          if (rng.nextDouble() < 0.14) {
            paint.color = const Color(0xFF38BDF8).withValues(alpha: 0.25);
            canvas.drawCircle(
              Offset(x * ts + ts * 0.5, y * ts + ts * 0.5),
              2.5,
              paint,
            );
          }
        } else {
          paint.color = const Color(0xFF10131C);
          canvas.drawRect(rect, paint);
          // Subtle rock wall edge highlight if adjacent to floor
          final bool nearFloor = (y + 1 < size && walkable[y + 1][x]);
          if (nearFloor) {
            paint.color = const Color(0xFF3B4254);
            canvas.drawRect(
              Rect.fromLTWH(x * ts, (y + 1) * ts - 10, ts + 0.6, 10),
              paint,
            );
          }
        }
      }
    }

    return recorder.endRecording();
  }
}