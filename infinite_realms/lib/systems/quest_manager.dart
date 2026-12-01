import 'package:flutter/foundation.dart';
import '../core/config/item_catalog.dart';
import '../l10n/app_strings.dart';
import '../models/player_state.dart';
import '../models/quest_model.dart';
import 'inventory_manager.dart';

class QuestManager extends ChangeNotifier {
  static const List<QuestDefinition> _catalog = [
    // --- MAIN STORYLINE ---
    QuestDefinition(
      id: 'main_1_awakening',
      title: 'Chapter I: Awakening in the Wilds',
      titleHinglish: 'Adhyay I: Jungle Mein Nayi Shuruat',
      description:
          'Gather 6 Timber Logs from surrounding trees to establish your foothold in the realm.',
      descriptionHinglish:
          'Apna camp shuru karne ke liye aas-paas ke pedon se 6 Timber Logs kaat kar ikattha karein.',
      giverName: 'Elder Thorne',
      category: QuestCategory.mainStory,
      objectiveType: QuestObjectiveType.gatherWood,
      targetCount: 6,
      rewardGold: 40,
      rewardXp: 65,
      rewardItemId: 'healing_salve',
      rewardItemQty: 2,
    ),
    QuestDefinition(
      id: 'main_2_frontier_forge',
      title: 'Chapter II: Forge of the Frontier',
      titleHinglish: 'Adhyay II: Hathiyar Aur Camp Ki Taiyari',
      description:
          'Craft 3 tools, stations, or provisions to equip yourself for deeper exploration.',
      descriptionHinglish:
          'Aage ki yatra ke liye 3 tools, stations ya khane ki cheezein Craft (Banao) karein.',
      giverName: 'Elder Thorne',
      category: QuestCategory.mainStory,
      objectiveType: QuestObjectiveType.craftItems,
      targetCount: 3,
      rewardGold: 65,
      rewardXp: 95,
      rewardItemId: 'iron_ingot',
      rewardItemQty: 2,
      prerequisiteQuestId: 'main_1_awakening',
    ),
    QuestDefinition(
      id: 'main_3_shadow_depths',
      title: 'Chapter III: Shadow of the Depths',
      titleHinglish: 'Adhyay III: Andheri Gufa Ka Rahasya',
      description:
          'Locate a Subterranean Cavern entrance in the hills or peaks and defeat its Magma Core Warden.',
      descriptionHinglish:
          'Pahadon mein ek Cavern Entrance dhundhein aur andar jaakar Magma Core Warden Boss ko harayein.',
      giverName: 'Elder Thorne',
      category: QuestCategory.mainStory,
      objectiveType: QuestObjectiveType.clearDungeons,
      targetCount: 1,
      rewardGold: 120,
      rewardXp: 160,
      rewardItemId: 'hunter_bow',
      rewardItemQty: 1,
      prerequisiteQuestId: 'main_2_frontier_forge',
    ),
    QuestDefinition(
      id: 'main_4_sovereign',
      title: 'Chapter IV: Sovereign of Infinite Realms',
      titleHinglish: 'Adhyay IV: Infinite Realms Ka Vijeta',
      description:
          'Prove your mastery over the wilderness by slaying 2 Apex Biome Bosses.',
      descriptionHinglish:
          'Jungle aur pahadon ke 2 bade Apex Biome Bosses ko harakar apni taaqat saabit karein.',
      giverName: 'Elder Thorne',
      category: QuestCategory.mainStory,
      objectiveType: QuestObjectiveType.defeatBosses,
      targetCount: 2,
      rewardGold: 250,
      rewardXp: 300,
      rewardItemId: 'swiftwind_charm',
      rewardItemQty: 1,
      prerequisiteQuestId: 'main_3_shadow_depths',
    ),

    // --- SIDE QUESTS ---
    QuestDefinition(
      id: 'side_quarry_work',
      title: 'Stone & Iron Prospector',
      titleHinglish: 'Patthar Aur Loha Khoji',
      description: 'Mine 8 Granite Stones or Ore Veins across the highlands.',
      descriptionHinglish:
          'Chattanon se 8 Granite Stone ya Iron/Gold Ore mine karke ikattha karein.',
      giverName: 'Caravan Master Mira',
      category: QuestCategory.sideQuest,
      objectiveType: QuestObjectiveType.mineStoneOrOre,
      targetCount: 8,
      rewardGold: 45,
      rewardXp: 55,
      rewardItemId: 'stone_pickaxe',
      rewardItemQty: 1,
    ),
    QuestDefinition(
      id: 'side_wild_hunt',
      title: 'Clearing the Roads',
      titleHinglish: 'Raaston Ki Suraksha',
      description: 'Defeat 5 hostile beasts or raiders threatening travelers.',
      descriptionHinglish:
          'Musafiron ko tang karne wale 5 jungli janwaron ya dakuon ko harayein.',
      giverName: 'Ranger Kael',
      category: QuestCategory.sideQuest,
      objectiveType: QuestObjectiveType.defeatEnemies,
      targetCount: 5,
      rewardGold: 55,
      rewardXp: 75,
      rewardItemId: 'iron_arrow',
      rewardItemQty: 12,
    ),
    QuestDefinition(
      id: 'side_runic_seeker',
      title: 'Whispers of the Ancients',
      titleHinglish: 'Purane Runic Monoliths Ki Khoj',
      description:
          'Activate 2 Runic Monolith landmarks scattered across the world.',
      descriptionHinglish:
          'Duniya mein faile 2 purane Runic Monoliths ko chhookar activate karein.',
      giverName: 'Elder Thorne',
      category: QuestCategory.sideQuest,
      objectiveType: QuestObjectiveType.discoverLandmarks,
      targetCount: 2,
      rewardGold: 80,
      rewardXp: 110,
      rewardItemId: 'gold_ingot',
      rewardItemQty: 1,
    ),
    QuestDefinition(
      id: 'side_master_builder',
      title: 'Homestead Architect',
      titleHinglish: 'Apna Surakshit Base Banao',
      description: 'Construct 4 defensive walls, gates, chests, or cabins.',
      descriptionHinglish:
          'GHAR (Build) mode se 4 deewarein, darwaze, tijori ya cabin banayein.',
      giverName: 'Caravan Master Mira',
      category: QuestCategory.sideQuest,
      objectiveType: QuestObjectiveType.buildStructures,
      targetCount: 4,
      rewardGold: 70,
      rewardXp: 90,
      rewardItemId: 'iron_chestplate',
      rewardItemQty: 1,
    ),
  ];

  final List<QuestProgress> quests =
      _catalog.map((def) => QuestProgress(definition: def)).toList();

  final Map<QuestObjectiveType, int> lifetimeStats = {
    for (final QuestObjectiveType t in QuestObjectiveType.values) t: 0,
  };

  final Set<String> discoveredLandmarkIds = {};
  final List<String> discoveredLandmarkNames = [];

  final List<AchievementItem> achievements = [
    AchievementItem(
      id: 'ach_first_blood',
      title: 'First Skirmish',
      titleHinglish: 'Pehli Jeet',
      description: 'Defeat your first hostile creature in the wild.',
      descriptionHinglish: 'Jungle mein apne pehle dushman ko harayein.',
      metricType: QuestObjectiveType.defeatEnemies,
      targetValue: 1,
    ),
    AchievementItem(
      id: 'ach_lumberjack',
      title: 'Master Woodsman',
      titleHinglish: 'Lakdi Ka Ustaad',
      description: 'Harvest 25 Timber Logs.',
      descriptionHinglish: 'Kul 25 Timber Logs kaat kar ikattha karein.',
      metricType: QuestObjectiveType.gatherWood,
      targetValue: 25,
    ),
    AchievementItem(
      id: 'ach_architect',
      title: 'Frontier Builder',
      titleHinglish: 'Base Nirmata',
      description: 'Construct 5 structures in the overworld.',
      descriptionHinglish: 'Duniya mein 5 structures banayein.',
      metricType: QuestObjectiveType.buildStructures,
      targetValue: 5,
    ),
    AchievementItem(
      id: 'ach_explorer',
      title: 'Runic Cartographer',
      titleHinglish: 'Rahasya Khoji',
      description: 'Discover and activate 3 Runic Monolith landmarks.',
      descriptionHinglish: '3 Runic Monolith landmarks khojein aur activate karein.',
      metricType: QuestObjectiveType.discoverLandmarks,
      targetValue: 3,
    ),
    AchievementItem(
      id: 'ach_boss_slayer',
      title: 'Apex Vanquisher',
      titleHinglish: 'Maha-Boss Vijeta',
      description: 'Slay an Apex Biome or Dungeon Boss.',
      descriptionHinglish: 'Kisi bhi bade Biome ya Dungeon Boss ko harayein.',
      metricType: QuestObjectiveType.defeatBosses,
      targetValue: 1,
    ),
  ];

  List<QuestProgress> get visibleQuests {
    return quests.where((q) {
      final String? prereq = q.definition.prerequisiteQuestId;
      if (prereq == null) return true;
      final QuestProgress parent =
          quests.firstWhere((item) => item.definition.id == prereq);
      return parent.isClaimed;
    }).toList();
  }

  QuestProgress? get activeMainQuest {
    for (final QuestProgress q in visibleQuests) {
      if (q.definition.category == QuestCategory.mainStory && !q.isClaimed) {
        return q;
      }
    }
    return null;
  }

  int get claimableCount =>
      visibleQuests.where((q) => q.isCompleted && !q.isClaimed).length;

  String? recordEvent(QuestObjectiveType type, [int amount = 1]) {
    if (amount <= 0) return null;
    lifetimeStats[type] = (lifetimeStats[type] ?? 0) + amount;

    String? bannerMessage;

    for (final QuestProgress q in visibleQuests) {
      if (q.isClaimed || q.definition.objectiveType != type) continue;
      final bool wasDone = q.isCompleted;
      q.currentCount =
          (q.currentCount + amount).clamp(0, q.definition.targetCount);
      if (!wasDone && q.isCompleted) {
        bannerMessage = AppStrings.isHinglish
            ? 'Mission Poora Hua! Inaam Lein: ${q.definition.localizedTitle}'
            : 'Quest Ready to Claim: ${q.definition.localizedTitle}';
      }
    }

    for (final AchievementItem ach in achievements) {
      if (!ach.unlocked &&
          ach.metricType == type &&
          (lifetimeStats[type] ?? 0) >= ach.targetValue) {
        ach.unlocked = true;
        bannerMessage ??= AppStrings.isHinglish
            ? 'Achievement Khul Gaya: ${ach.localizedTitle}!'
            : 'Achievement Unlocked: ${ach.localizedTitle}!';
      }
    }

    notifyListeners();
    return bannerMessage;
  }

  bool registerLandmarkDiscovery(String propId, String displayName) {
    if (discoveredLandmarkIds.contains(propId)) return false;
    discoveredLandmarkIds.add(propId);
    discoveredLandmarkNames.add(displayName);
    recordEvent(QuestObjectiveType.discoverLandmarks, 1);
    notifyListeners();
    return true;
  }

  String? claimReward({
    required QuestProgress quest,
    required PlayerState playerState,
    required InventoryManager inventory,
  }) {
    if (!quest.isCompleted || quest.isClaimed) return null;

    quest.isClaimed = true;
    playerState.gold += quest.definition.rewardGold;
    final bool leveledUp = playerState.grantXp(quest.definition.rewardXp);
    if (leveledUp) {
      inventory.syncPlayerMaxStats(playerState);
    }

    String itemNote = '';
    if (quest.definition.rewardItemId != null) {
      final String id = quest.definition.rewardItemId!;
      inventory.addItem(id, quantity: quest.definition.rewardItemQty);
      itemNote = ' & ${ItemCatalog.get(id).name}';
    }

    notifyListeners();
    return AppStrings.isHinglish
        ? 'Inaam Mila: +${quest.definition.rewardGold}G, +${quest.definition.rewardXp} XP$itemNote!'
        : 'Claimed +${quest.definition.rewardGold}G, +${quest.definition.rewardXp} XP$itemNote!';
  }
}