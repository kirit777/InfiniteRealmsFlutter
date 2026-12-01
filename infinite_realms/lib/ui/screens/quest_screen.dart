import 'package:flutter/material.dart';
import '../../core/config/item_catalog.dart';
import '../../l10n/app_strings.dart';
import '../../models/player_state.dart';
import '../../models/quest_model.dart';
import '../../systems/inventory_manager.dart';
import '../../systems/quest_manager.dart';
import '../theme/app_theme.dart';

class QuestScreen extends StatelessWidget {
  final QuestManager questManager;
  final PlayerState playerState;
  final InventoryManager inventory;
  final void Function(String message) onFeedback;

  const QuestScreen({
    super.key,
    required this.questManager,
    required this.playerState,
    required this.inventory,
    required this.onFeedback,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.panelDark,
        elevation: 0,
        title: Text(
          AppStrings.tr('quest_journal_title'),
          style: const TextStyle(
            color: AppTheme.accentGold,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: questManager,
        builder: (context, _) {
          final List<QuestProgress> visible = questManager.visibleQuests;
          final List<QuestProgress> mainQuests = visible
              .where((q) => q.definition.category == QuestCategory.mainStory)
              .toList();
          final List<QuestProgress> sideQuests = visible
              .where((q) => q.definition.category == QuestCategory.sideQuest)
              .toList();

          return Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: _QuestColumn(
                    header: AppStrings.tr('main_storyline'),
                    headerColor: AppTheme.accentGold,
                    quests: mainQuests,
                    onClaim: (q) {
                      final String? msg = questManager.claimReward(
                        quest: q,
                        playerState: playerState,
                        inventory: inventory,
                      );
                      if (msg != null) onFeedback(msg);
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _QuestColumn(
                    header: AppStrings.tr('side_quests_bounties'),
                    headerColor: AppTheme.thirstBlue,
                    quests: sideQuests,
                    onClaim: (q) {
                      final String? msg = questManager.claimReward(
                        quest: q,
                        playerState: playerState,
                        inventory: inventory,
                      );
                      if (msg != null) onFeedback(msg);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QuestColumn extends StatelessWidget {
  final String header;
  final Color headerColor;
  final List<QuestProgress> quests;
  final void Function(QuestProgress quest) onClaim;

  const _QuestColumn({
    required this.header,
    required this.headerColor,
    required this.quests,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.panelDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderGold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            header,
            style: TextStyle(
              color: headerColor,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              itemCount: quests.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final QuestProgress q = quests[index];
                final QuestDefinition def = q.definition;
                final String? itemRewardName = def.rewardItemId != null
                    ? '${ItemCatalog.get(def.rewardItemId!).name} x${def.rewardItemQty}'
                    : null;

                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: q.isClaimed
                          ? Colors.white12
                          : (q.isCompleted
                              ? AppTheme.staminaGreen
                              : Colors.white24),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              def.localizedTitle,
                              style: TextStyle(
                                color: q.isClaimed
                                    ? Colors.white54
                                    : Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Text(
                            '${q.currentCount}/${def.targetCount}',
                            style: TextStyle(
                              color: q.isCompleted
                                  ? AppTheme.staminaGreen
                                  : AppTheme.accentGold,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        def.localizedDescription,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: q.ratio,
                          minHeight: 5,
                          backgroundColor: Colors.white12,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            q.isCompleted
                                ? AppTheme.staminaGreen
                                : headerColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${AppStrings.tr('reward_prefix')}: ${def.rewardGold}G • ${def.rewardXp} XP${itemRewardName != null ? ' • $itemRewardName' : ''}',
                              style: const TextStyle(
                                color: AppTheme.accentGold,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (q.isClaimed)
                            Text(
                              AppStrings.tr('completed_tag'),
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          else if (q.isCompleted)
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.staminaGreen,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => onClaim(q),
                              child: Text(
                                AppStrings.tr('claim_reward_btn'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}