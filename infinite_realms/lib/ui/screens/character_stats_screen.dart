import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../models/player_state.dart';
import '../../models/quest_model.dart';
import '../../systems/inventory_manager.dart';
import '../../systems/quest_manager.dart';
import '../theme/app_theme.dart';

class CharacterStatsScreen extends StatelessWidget {
  final PlayerState playerState;
  final InventoryManager inventory;
  final QuestManager questManager;

  const CharacterStatsScreen({
    super.key,
    required this.playerState,
    required this.inventory,
    required this.questManager,
  });

  @override
  Widget build(BuildContext context) {
    final Map<QuestObjectiveType, int> stats = questManager.lifetimeStats;

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.panelDark,
        elevation: 0,
        title: Text(
          AppStrings.tr('hero_stats_title'),
          style: const TextStyle(
            color: AppTheme.accentGold,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.panelDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderGold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppStrings.tr('adventurer_level')} ${playerState.level}',
                      style: const TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'XP: ${playerState.xp} / ${playerState.xpToNextLevel}  •  Gold: ${playerState.gold}G',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                    const Divider(color: Colors.white12, height: 18),
                    _MetricRow('Max Health', '${playerState.maxHealth.round()} HP'),
                    _MetricRow(
                        'Max Stamina', '${playerState.maxStamina.round()} STM'),
                    _MetricRow(
                        'Melee Attack', '${inventory.attackDamage.round()} DMG'),
                    _MetricRow(
                        'Armor Defense', '${inventory.totalDefense.round()} DEF'),
                    _MetricRow('Woodcutting Power',
                        '${inventory.woodcuttingMultiplier.toStringAsFixed(1)}x'),
                    _MetricRow('Mining Power',
                        '${inventory.miningMultiplier.toStringAsFixed(1)}x'),
                    _MetricRow('Movement Speed',
                        '${(inventory.speedMultiplier * 100).round()}%'),
                    const Divider(color: Colors.white12, height: 18),
                    Text(
                      AppStrings.tr('expedition_records'),
                      style: const TextStyle(
                        color: AppTheme.thirstBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _MetricRow('Foes Defeated',
                        '${stats[QuestObjectiveType.defeatEnemies] ?? 0}'),
                    _MetricRow('Bosses Vanquished',
                        '${stats[QuestObjectiveType.defeatBosses] ?? 0}'),
                    _MetricRow('Timber Harvested',
                        '${stats[QuestObjectiveType.gatherWood] ?? 0}'),
                    _MetricRow('Ores & Stone Mined',
                        '${stats[QuestObjectiveType.mineStoneOrOre] ?? 0}'),
                    _MetricRow('Structures Built',
                        '${stats[QuestObjectiveType.buildStructures] ?? 0}'),
                    _MetricRow('Dungeons Cleared',
                        '${stats[QuestObjectiveType.clearDungeons] ?? 0}'),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.panelDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderGold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.tr('realm_achievements'),
                      style: const TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.separated(
                        itemCount: questManager.achievements.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final AchievementItem ach =
                              questManager.achievements[index];
                          final int current = stats[ach.metricType] ?? 0;

                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.black38,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ach.unlocked
                                    ? AppTheme.accentGold
                                    : Colors.white12,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  ach.unlocked
                                      ? Icons.emoji_events
                                      : Icons.lock_outline,
                                  color: ach.unlocked
                                      ? AppTheme.accentGold
                                      : Colors.white38,
                                  size: 24,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ach.localizedTitle,
                                        style: TextStyle(
                                          color: ach.unlocked
                                              ? Colors.white
                                              : Colors.white60,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      Text(
                                        ach.localizedDescription,
                                        style: const TextStyle(
                                          color: Colors.white54,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${current.clamp(0, ach.targetValue)}/${ach.targetValue}',
                                  style: TextStyle(
                                    color: ach.unlocked
                                        ? AppTheme.staminaGreen
                                        : Colors.white54,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetricRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}