import 'dart:convert';
import 'package:flame/components.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/item_model.dart';
import '../models/player_state.dart';
import '../models/quest_model.dart';
import '../models/world_prop.dart';
import '../systems/inventory_manager.dart';
import '../systems/quest_manager.dart';
import '../world/chunk_manager.dart';
import '../world/environment_controller.dart';

class SavedWorldMetadata {
  final int slotIndex;
  final int worldSeed;
  final String worldName;
  final int playerLevel;
  final int gold;
  final int dayCount;
  final String savedAtIso;

  const SavedWorldMetadata({
    required this.slotIndex,
    required this.worldSeed,
    required this.worldName,
    required this.playerLevel,
    required this.gold,
    required this.dayCount,
    required this.savedAtIso,
  });
}

class SaveSystem {
  SaveSystem._();

  static const int maxSlots = 3;
  static const String _legacyKey = 'infinite_realms_save_slot_v1';

  static String _keyForSlot(int slotIndex) =>
      'infinite_realms_save_slot_v2_$slotIndex';

  static Future<String?> _readRawSlot(
      SharedPreferences prefs, int slotIndex) async {
    final String? v2 = prefs.getString(_keyForSlot(slotIndex));
    if (v2 != null && v2.isNotEmpty) return v2;

    // Migrate legacy single-slot save into Slot 0 transparently
    if (slotIndex == 0) {
      final String? legacy = prefs.getString(_legacyKey);
      if (legacy != null && legacy.isNotEmpty) {
        await prefs.setString(_keyForSlot(0), legacy);
        return legacy;
      }
    }
    return null;
  }

  static Future<List<SavedWorldMetadata?>> loadAllSlotMetadata() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<SavedWorldMetadata?> results = [];
    for (int i = 0; i < maxSlots; i++) {
      results.add(await _parseSlotMetadata(prefs, i));
    }
    return results;
  }

  static Future<SavedWorldMetadata?> _parseSlotMetadata(
    SharedPreferences prefs,
    int slotIndex,
  ) async {
    final String? raw = await _readRawSlot(prefs, slotIndex);
    if (raw == null || raw.isEmpty) return null;

    try {
      final Map<String, dynamic> map = jsonDecode(raw) as Map<String, dynamic>;
      final Map<String, dynamic> player =
          map['player'] as Map<String, dynamic>;
      final Map<String, dynamic> env = map['env'] as Map<String, dynamic>;

      return SavedWorldMetadata(
        slotIndex: slotIndex,
        worldSeed: map['worldSeed'] as int,
        worldName: map['worldName'] as String? ?? 'Saved Realm',
        playerLevel: player['level'] as int? ?? 1,
        gold: player['gold'] as int? ?? 0,
        dayCount: env['dayCount'] as int? ?? 1,
        savedAtIso: map['savedAt'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> deleteSaveSlot(int slotIndex) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyForSlot(slotIndex));
    if (slotIndex == 0) {
      await prefs.remove(_legacyKey);
    }
  }

  static Future<void> saveGame({
    required int slotIndex,
    required int worldSeed,
    required String worldName,
    required PlayerState playerState,
    required InventoryManager inventory,
    required QuestManager questManager,
    required EnvironmentController environment,
    required List<WorldProp> playerBuiltStructures,
    required Set<String> openedChestIds,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int safeSlot = slotIndex.clamp(0, maxSlots - 1);

    final Map<String, dynamic> payload = {
      'slotIndex': safeSlot,
      'worldSeed': worldSeed,
      'worldName': worldName,
      'savedAt': DateTime.now().toIso8601String(),
      'player': {
        'x': playerState.position.x,
        'y': playerState.position.y,
        'facingAngle': playerState.facingAngle,
        'health': playerState.health,
        'maxHealth': playerState.maxHealth,
        'stamina': playerState.stamina,
        'maxStamina': playerState.maxStamina,
        'hunger': playerState.hunger,
        'maxHunger': playerState.maxHunger,
        'thirst': playerState.thirst,
        'maxThirst': playerState.maxThirst,
        'level': playerState.level,
        'xp': playerState.xp,
        'xpToNextLevel': playerState.xpToNextLevel,
        'gold': playerState.gold,
      },
      'env': {
        'timeOfDayHours': environment.timeOfDayHours,
        'dayCount': environment.dayCount,
        'weather': environment.currentWeather.index,
      },
      'inventory': {
        'slots': inventory.slots
            .map((item) => item == null
                ? null
                : {
                    'itemId': item.itemId,
                    'quantity': item.quantity,
                    'durability': item.durability,
                  })
            .toList(),
        'equipped': inventory.equipped.map(
          (slot, item) => MapEntry(
            slot.name,
            item == null
                ? null
                : {
                    'itemId': item.itemId,
                    'quantity': item.quantity,
                    'durability': item.durability,
                  },
          ),
        ),
      },
      'quests': {
        'progress': questManager.quests
            .map((q) => {
                  'id': q.definition.id,
                  'currentCount': q.currentCount,
                  'isClaimed': q.isClaimed,
                })
            .toList(),
        'stats': questManager.lifetimeStats.map(
          (k, v) => MapEntry(k.name, v),
        ),
        'landmarks': questManager.discoveredLandmarkIds.toList(),
        'landmarkNames': questManager.discoveredLandmarkNames,
        'achievements': questManager.achievements
            .where((a) => a.unlocked)
            .map((a) => a.id)
            .toList(),
      },
      'openedChests': openedChestIds.toList(),
      'builtStructures': playerBuiltStructures
          .where((p) => !p.isDestroyed)
          .map((p) => {
                'id': p.id,
                'type': p.type.name,
                'x': p.position.x,
                'y': p.position.y,
                'collisionRadius': p.collisionRadius,
                'visualRadius': p.visualRadius,
                'isSolid': p.isSolid,
                'variantSeed': p.variantSeed,
                'health': p.health,
                'maxHealth': p.maxHealth,
                'isDoorOpen': p.isDoorOpen,
                'chestSlots': p.chestSlots
                    ?.map((item) => item == null
                        ? null
                        : {
                            'itemId': item.itemId,
                            'quantity': item.quantity,
                            'durability': item.durability,
                          })
                    .toList(),
              })
          .toList(),
    };

    await prefs.setString(_keyForSlot(safeSlot), jsonEncode(payload));
  }

  static Future<bool> restoreIntoGame({
    required int slotIndex,
    required PlayerState playerState,
    required InventoryManager inventory,
    required QuestManager questManager,
    required EnvironmentController environment,
    required ChunkManager chunkManager,
    required List<WorldProp> playerBuiltStructuresOut,
    required Set<String> openedChestIdsOut,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = await _readRawSlot(prefs, slotIndex.clamp(0, maxSlots - 1));
    if (raw == null || raw.isEmpty) return false;

    try {
      final Map<String, dynamic> map = jsonDecode(raw) as Map<String, dynamic>;

      final Map<String, dynamic> p = map['player'] as Map<String, dynamic>;
      playerState.position = Vector2(
        (p['x'] as num).toDouble(),
        (p['y'] as num).toDouble(),
      );
      playerState.facingAngle = (p['facingAngle'] as num).toDouble();
      playerState.maxHealth = (p['maxHealth'] as num).toDouble();
      playerState.health = (p['health'] as num).toDouble();
      playerState.maxStamina = (p['maxStamina'] as num).toDouble();
      playerState.stamina = (p['stamina'] as num).toDouble();
      playerState.maxHunger = (p['maxHunger'] as num).toDouble();
      playerState.hunger = (p['hunger'] as num).toDouble();
      playerState.maxThirst = (p['maxThirst'] as num).toDouble();
      playerState.thirst = (p['thirst'] as num).toDouble();
      playerState.level = p['level'] as int;
      playerState.xp = p['xp'] as int;
      playerState.xpToNextLevel = p['xpToNextLevel'] as int;
      playerState.gold = p['gold'] as int;

      final Map<String, dynamic> env = map['env'] as Map<String, dynamic>;
      environment.timeOfDayHours = (env['timeOfDayHours'] as num).toDouble();
      environment.dayCount = env['dayCount'] as int;
      final int wIdx = env['weather'] as int;
      if (wIdx >= 0 && wIdx < WeatherType.values.length) {
        environment.currentWeather = WeatherType.values[wIdx];
      }

      final Map<String, dynamic> invMap =
          map['inventory'] as Map<String, dynamic>;
      final List<dynamic> slotList = invMap['slots'] as List<dynamic>;
      for (int i = 0;
          i < InventoryManager.backpackCapacity && i < slotList.length;
          i++) {
        final dynamic entry = slotList[i];
        if (entry == null) {
          inventory.slots[i] = null;
        } else {
          final Map<String, dynamic> m = entry as Map<String, dynamic>;
          inventory.slots[i] = InventoryItem(
            itemId: m['itemId'] as String,
            quantity: m['quantity'] as int,
            durability: m['durability'] as int?,
          );
        }
      }

      final Map<String, dynamic> eqMap =
          invMap['equipped'] as Map<String, dynamic>;
      for (final EquipSlotType slotType in EquipSlotType.values) {
        final dynamic entry = eqMap[slotType.name];
        if (entry == null) {
          inventory.equipped[slotType] = null;
        } else {
          final Map<String, dynamic> m = entry as Map<String, dynamic>;
          inventory.equipped[slotType] = InventoryItem(
            itemId: m['itemId'] as String,
            quantity: m['quantity'] as int,
            durability: m['durability'] as int?,
          );
        }
      }
      inventory.syncPlayerMaxStats(playerState);

      final Map<String, dynamic> qMap = map['quests'] as Map<String, dynamic>;
      final List<dynamic> qProgList = qMap['progress'] as List<dynamic>;
      for (final dynamic qp in qProgList) {
        final Map<String, dynamic> m = qp as Map<String, dynamic>;
        final String id = m['id'] as String;
        for (final QuestProgress target in questManager.quests) {
          if (target.definition.id == id) {
            target.currentCount = m['currentCount'] as int;
            target.isClaimed = m['isClaimed'] as bool;
          }
        }
      }

      final Map<String, dynamic> statsMap =
          qMap['stats'] as Map<String, dynamic>;
      for (final QuestObjectiveType t in QuestObjectiveType.values) {
        if (statsMap.containsKey(t.name)) {
          questManager.lifetimeStats[t] = statsMap[t.name] as int;
        }
      }

      questManager.discoveredLandmarkIds
        ..clear()
        ..addAll((qMap['landmarks'] as List<dynamic>).cast<String>());
      questManager.discoveredLandmarkNames
        ..clear()
        ..addAll((qMap['landmarkNames'] as List<dynamic>).cast<String>());

      final Set<String> unlockedAch =
          (qMap['achievements'] as List<dynamic>).cast<String>().toSet();
      for (final AchievementItem ach in questManager.achievements) {
        ach.unlocked = unlockedAch.contains(ach.id);
      }

      openedChestIdsOut
        ..clear()
        ..addAll((map['openedChests'] as List<dynamic>).cast<String>());

      chunkManager.updateAround(playerState.position);

      final List<dynamic> builtList = map['builtStructures'] as List<dynamic>;
      playerBuiltStructuresOut.clear();
      for (final dynamic b in builtList) {
        final Map<String, dynamic> m = b as Map<String, dynamic>;
        final String typeName = m['type'] as String;
        final WorldPropType propType = WorldPropType.values.firstWhere(
          (e) => e.name == typeName,
          orElse: () => WorldPropType.woodenWall,
        );

        List<InventoryItem?>? chestSlots;
        if (m['chestSlots'] != null) {
          final List<dynamic> rawSlots = m['chestSlots'] as List<dynamic>;
          chestSlots = rawSlots.map((s) {
            if (s == null) return null;
            final Map<String, dynamic> sm = s as Map<String, dynamic>;
            return InventoryItem(
              itemId: sm['itemId'] as String,
              quantity: sm['quantity'] as int,
              durability: sm['durability'] as int?,
            );
          }).toList();
        }

        final WorldProp prop = WorldProp(
          id: m['id'] as String,
          type: propType,
          position: Vector2(
            (m['x'] as num).toDouble(),
            (m['y'] as num).toDouble(),
          ),
          collisionRadius: (m['collisionRadius'] as num).toDouble(),
          visualRadius: (m['visualRadius'] as num).toDouble(),
          isSolid: m['isSolid'] as bool,
          variantSeed: m['variantSeed'] as int,
          maxHealth: (m['maxHealth'] as num).toDouble(),
          isDoorOpen: m['isDoorOpen'] as bool? ?? false,
          isPlayerBuilt: true,
          chestSlots: chestSlots,
        )..health = (m['health'] as num).toDouble();

        playerBuiltStructuresOut.add(prop);
        chunkManager.insertCustomProp(prop);
      }

      return true;
    } catch (_) {
      return false;
    }
  }
}