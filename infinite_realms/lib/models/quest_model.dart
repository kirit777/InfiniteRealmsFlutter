import '../l10n/app_strings.dart';

enum QuestCategory {
  mainStory,
  sideQuest,
}

enum QuestObjectiveType {
  gatherWood,
  mineStoneOrOre,
  defeatEnemies,
  defeatBosses,
  craftItems,
  buildStructures,
  discoverLandmarks,
  clearDungeons,
  reachLevel,
}

class QuestDefinition {
  final String id;
  final String title;
  final String titleHinglish;
  final String description;
  final String descriptionHinglish;
  final String giverName;
  final QuestCategory category;
  final QuestObjectiveType objectiveType;
  final int targetCount;
  final int rewardGold;
  final int rewardXp;
  final String? rewardItemId;
  final int rewardItemQty;
  final String? prerequisiteQuestId;

  const QuestDefinition({
    required this.id,
    required this.title,
    required this.titleHinglish,
    required this.description,
    required this.descriptionHinglish,
    required this.giverName,
    required this.category,
    required this.objectiveType,
    required this.targetCount,
    required this.rewardGold,
    required this.rewardXp,
    this.rewardItemId,
    this.rewardItemQty = 1,
    this.prerequisiteQuestId,
  });

  String get localizedTitle => AppStrings.isHinglish ? titleHinglish : title;
  String get localizedDescription =>
      AppStrings.isHinglish ? descriptionHinglish : description;
}

class QuestProgress {
  final QuestDefinition definition;
  int currentCount;
  bool isClaimed;

  QuestProgress({
    required this.definition,
    this.currentCount = 0,
    this.isClaimed = false,
  });

  bool get isCompleted => currentCount >= definition.targetCount;
  double get ratio => definition.targetCount <= 0
      ? 1.0
      : (currentCount / definition.targetCount).clamp(0.0, 1.0);
}

class AchievementItem {
  final String id;
  final String title;
  final String titleHinglish;
  final String description;
  final String descriptionHinglish;
  final QuestObjectiveType metricType;
  final int targetValue;
  bool unlocked;

  AchievementItem({
    required this.id,
    required this.title,
    required this.titleHinglish,
    required this.description,
    required this.descriptionHinglish,
    required this.metricType,
    required this.targetValue,
    this.unlocked = false,
  });

  String get localizedTitle => AppStrings.isHinglish ? titleHinglish : title;
  String get localizedDescription =>
      AppStrings.isHinglish ? descriptionHinglish : description;
}