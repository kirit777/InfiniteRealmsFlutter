import 'dart:async' as async;
import 'dart:math';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../audio/sound_manager.dart';
import '../../core/config/game_config.dart';
import '../../core/config/item_catalog.dart';
import '../../core/utils/onboarding_prefs.dart';
import '../../game/infinite_realms_game.dart';
import '../../l10n/app_strings.dart';
import '../../models/npc_model.dart';
import '../../models/quest_model.dart';
import '../../models/world_prop.dart';
import '../../systems/building_system.dart';
import '../../systems/crafting_system.dart';
import '../theme/app_theme.dart';
import '../widgets/coachmark_tutorial_overlay.dart';
import '../widgets/item_artwork_widget.dart';
import '../widgets/mini_map_widget.dart';
import 'character_stats_screen.dart';
import 'crafting_screen.dart';
import 'inventory_screen.dart';
import 'merchant_shop_screen.dart';
import 'quest_screen.dart';
import 'settings_screen.dart';
import 'storage_chest_screen.dart';
import 'world_map_screen.dart';

class GameplayScreen extends StatefulWidget {
  final int saveSlot;
  final int worldSeed;
  final String worldName;
  final bool loadFromSave;

  const GameplayScreen({
    super.key,
    this.saveSlot = 0,
    required this.worldSeed,
    required this.worldName,
    this.loadFromSave = false,
  });

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> {
  late final InfiniteRealmsGame _game;
  final FocusNode _focusNode = FocusNode();
  final Set<LogicalKeyboardKey> _pressedKeys = {};
  bool _isPaused = false;
  bool _showCoachmarks = false;
  bool _isBottomBarExpanded = true;
  async.Timer? _toastClearTimer;

  final GlobalKey _joystickAnchorKey = GlobalKey();
  final GlobalKey _actionButtonsKey = GlobalKey();
  final GlobalKey _vitalsCardKey = GlobalKey();
  final GlobalKey _clockBarKey = GlobalKey();
  final GlobalKey _miniMapKey = GlobalKey();

  List<CoachmarkTarget> _buildTutorialTargets() {
    return [
      CoachmarkTarget(
        targetKey: _joystickAnchorKey,
        stepTag: AppStrings.tr('tut_1_tag'),
        title: AppStrings.tr('tut_1_title'),
        description: AppStrings.tr('tut_1_desc'),
        icon: Icons.gamepad,
        accentColor: AppTheme.accentGold,
        isCircular: true,
        padding: 8,
      ),
      CoachmarkTarget(
        targetKey: _actionButtonsKey,
        stepTag: AppStrings.tr('tut_2_tag'),
        title: AppStrings.tr('tut_2_title'),
        description: AppStrings.tr('tut_2_desc'),
        icon: Icons.gavel,
        accentColor: AppTheme.healthRed,
        padding: 8,
      ),
      CoachmarkTarget(
        targetKey: _vitalsCardKey,
        stepTag: AppStrings.tr('tut_3_tag'),
        title: AppStrings.tr('tut_3_title'),
        description: AppStrings.tr('tut_3_desc'),
        icon: Icons.favorite,
        accentColor: AppTheme.staminaGreen,
        padding: 6,
      ),
      CoachmarkTarget(
        targetKey: _clockBarKey,
        stepTag: AppStrings.tr('tut_4_tag'),
        title: AppStrings.tr('tut_4_title'),
        description: AppStrings.tr('tut_4_desc'),
        icon: Icons.wb_twilight,
        accentColor: AppTheme.hungerAmber,
        padding: 6,
      ),
      CoachmarkTarget(
        targetKey: _miniMapKey,
        stepTag: AppStrings.tr('tut_5_tag'),
        title: AppStrings.tr('tut_5_title'),
        description: AppStrings.tr('tut_5_desc'),
        icon: Icons.explore,
        accentColor: AppTheme.thirstBlue,
        padding: 6,
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    _game = InfiniteRealmsGame(
      saveSlot: widget.saveSlot,
      worldSeed: widget.worldSeed,
      worldName: widget.worldName,
      loadFromSave: widget.loadFromSave,
    );
    _game.toastNotifier.addListener(_onToastChanged);
    _game.openChestNotifier.addListener(_onOpenChestRequested);
    _game.activeNpcNotifier.addListener(_onNpcInteractionRequested);

    _checkFirstTimeTutorial();
  }

  Future<void> _onNpcInteractionRequested() async {
    final NpcEntity? npc = _game.activeNpcNotifier.value;
    if (npc == null || !mounted) return;
    _game.activeNpcNotifier.value = null;

    _game.resetControlsBeforeModal();
    _game.pauseEngine();
    if (npc.role == NpcRole.wanderingMerchant) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MerchantShopScreen(
            merchant: npc,
            playerState: _game.playerState,
            inventory: _game.inventory,
            onFeedback: (msg) {
              SoundManager.instance.playSfx(GameSound.pickup);
              _game.showToast(msg);
            },
          ),
        ),
      );
    } else {
      final String localizedTitle = npc.id == 'npc_elder_thorne'
          ? AppStrings.tr('npc_elder_title')
          : AppStrings.tr('npc_kael_title');

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.bgDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppTheme.accentGold, width: 1.5),
          ),
          title: Text(
            '${npc.name} • $localizedTitle',
            style: const TextStyle(
              color: AppTheme.accentGold,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: npc.dialogueLines
                .map((line) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        line,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 13, height: 1.35),
                      ),
                    ))
                .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _openQuests();
              },
              child: Text(
                AppStrings.tr('open_quest_journal'),
                style: const TextStyle(
                    color: AppTheme.thirstBlue, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentGold,
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                AppStrings.tr('farewell'),
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      );
    }

    if (mounted) {
      _game.resumeEngine();
      _focusNode.requestFocus();
    }
  }

  Future<void> _onOpenChestRequested() async {
    final WorldProp? chest = _game.openChestNotifier.value;
    if (chest == null || !mounted) return;
    _game.openChestNotifier.value = null;

    _game.resetControlsBeforeModal();
    _game.pauseEngine();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StorageChestScreen(
          chestProp: chest,
          inventory: _game.inventory,
        ),
      ),
    );
    if (mounted) {
      _game.resumeEngine();
      _focusNode.requestFocus();
    }
  }

  Future<void> _checkFirstTimeTutorial() async {
    final bool seen = await OnboardingPrefs.hasSeenTutorial();
    if (!seen && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _showCoachmarks = true;
        });
        _game.resetControlsBeforeModal();
        _game.pauseEngine();
      });
    }
  }

  void _openCoachmarks() {
    setState(() {
      _isPaused = false;
      _showCoachmarks = true;
    });
    _game.resetControlsBeforeModal();
    _game.pauseEngine();
  }

  Future<void> _completeCoachmarks() async {
    await OnboardingPrefs.markTutorialSeen();
    if (!mounted) return;
    setState(() {
      _showCoachmarks = false;
      _isPaused = false;
    });
    _game.resumeEngine();
    _focusNode.requestFocus();
  }

  Future<void> _openInventory() async {
    if (_showCoachmarks || _isPaused) return;
    _game.resetControlsBeforeModal();
    _game.pauseEngine();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InventoryScreen(
          inventory: _game.inventory,
          playerState: _game.playerState,
          onPlaceProp: (slotIndex) => _game.placePropFromInventorySlot(slotIndex),
          onFeedback: (msg) => _game.showToast(msg),
        ),
      ),
    );
    if (mounted) {
      _game.resumeEngine();
      _focusNode.requestFocus();
    }
  }

  Future<void> _openCrafting() async {
    if (_showCoachmarks || _isPaused) return;
    final Set<CraftingStation> stations =
        _game.chunkManager.getAvailableStations(_game.playerState.position);
    _game.resetControlsBeforeModal();
    _game.pauseEngine();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CraftingScreen(
          inventory: _game.inventory,
          availableStations: stations,
          onFeedback: (msg) {
            SoundManager.instance.playSfx(GameSound.craft);
            _game.questManager.recordEvent(QuestObjectiveType.craftItems, 1);
            _game.showToast(msg);
          },
        ),
      ),
    );
    if (mounted) {
      _game.resumeEngine();
      _focusNode.requestFocus();
    }
  }

  Future<void> _openQuests() async {
    if (_showCoachmarks || _isPaused) return;
    _game.resetControlsBeforeModal();
    _game.pauseEngine();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QuestScreen(
          questManager: _game.questManager,
          playerState: _game.playerState,
          inventory: _game.inventory,
          onFeedback: (msg) {
            SoundManager.instance.playSfx(GameSound.levelUp);
            _game.showToast(msg);
          },
        ),
      ),
    );
    if (mounted) {
      _game.resumeEngine();
      _focusNode.requestFocus();
    }
  }

  Future<void> _openWorldMap() async {
    if (_showCoachmarks || _isPaused) return;
    final hud = _game.hudNotifier.value;
    if (hud == null) return;
    _game.resetControlsBeforeModal();
    _game.pauseEngine();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorldMapScreen(
          worldName: widget.worldName,
          worldSeed: widget.worldSeed,
          mapColors: _game.sampleMiniMapColors(28),
          playerPos: _game.playerState.position.clone(),
          biomeName: hud.biomeName,
          nearbyNpcs: _game.npcs,
          questManager: _game.questManager,
          isInDungeon: hud.isInDungeon,
          onFastTravelOrigin: _game.recallToOriginSanctuary,
        ),
      ),
    );
    if (mounted) {
      _game.resumeEngine();
      _focusNode.requestFocus();
    }
  }

  Future<void> _openCharacterStats() async {
    if (_showCoachmarks || _isPaused) return;
    _game.resetControlsBeforeModal();
    _game.pauseEngine();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CharacterStatsScreen(
          playerState: _game.playerState,
          inventory: _game.inventory,
          questManager: _game.questManager,
        ),
      ),
    );
    if (mounted) {
      _game.resumeEngine();
      _focusNode.requestFocus();
    }
  }

  Future<void> _openSettings() async {
    _game.resetControlsBeforeModal();
    _game.pauseEngine();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          onReplayTutorial: _openCoachmarks,
        ),
      ),
    );
    if (mounted && !_isPaused && !_showCoachmarks) {
      _game.resumeEngine();
      _focusNode.requestFocus();
    }
  }

  void _onToastChanged() {
    if (_game.toastNotifier.value != null) {
      _toastClearTimer?.cancel();
      _toastClearTimer = async.Timer(const Duration(seconds: 3), () {
        if (mounted) _game.toastNotifier.value = null;
      });
    }
  }

  @override
  void dispose() {
    _toastClearTimer?.cancel();
    _game.toastNotifier.removeListener(_onToastChanged);
    _game.openChestNotifier.removeListener(_onOpenChestRequested);
    _game.activeNpcNotifier.removeListener(_onNpcInteractionRequested);
    _focusNode.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (_showCoachmarks || _isPaused) return;

    if (event is KeyDownEvent) {
      _pressedKeys.add(event.logicalKey);
      if (event.logicalKey == LogicalKeyboardKey.digit1) {
        _game.selectHotbarSlot(0);
      } else if (event.logicalKey == LogicalKeyboardKey.digit2) {
        _game.selectHotbarSlot(1);
      } else if (event.logicalKey == LogicalKeyboardKey.digit3) {
        _game.selectHotbarSlot(2);
      } else if (event.logicalKey == LogicalKeyboardKey.digit4) {
        _game.selectHotbarSlot(3);
      } else if (event.logicalKey == LogicalKeyboardKey.digit5) {
        _game.selectHotbarSlot(4);
      } else if (event.logicalKey == LogicalKeyboardKey.digit6) {
        _game.selectHotbarSlot(5);
      } else if (event.logicalKey == LogicalKeyboardKey.space) {
        _game.triggerDodge();
      } else if (event.logicalKey == LogicalKeyboardKey.keyJ) {
        _game.triggerAttack();
      } else if (event.logicalKey == LogicalKeyboardKey.keyK) {
        _game.triggerBowShot();
      } else if (event.logicalKey == LogicalKeyboardKey.keyE) {
        _game.triggerInteract();
      } else if (event.logicalKey == LogicalKeyboardKey.keyB) {
        _game.toggleBuildMode();
      } else if (event.logicalKey == LogicalKeyboardKey.keyI) {
        _openInventory();
        return;
      } else if (event.logicalKey == LogicalKeyboardKey.keyC) {
        _openCrafting();
        return;
      } else if (event.logicalKey == LogicalKeyboardKey.keyL) {
        _openQuests();
        return;
      } else if (event.logicalKey == LogicalKeyboardKey.keyP) {
        _openCharacterStats();
        return;
      } else if (event.logicalKey == LogicalKeyboardKey.keyQ) {
        _game.quickConsumeFirstEdible();
      } else if (event.logicalKey == LogicalKeyboardKey.keyM) {
        SoundManager.instance.toggleMute();
      }
    } else if (event is KeyUpEvent) {
      _pressedKeys.remove(event.logicalKey);
    }

    double dx = 0;
    double dy = 0;
    if (_pressedKeys.contains(LogicalKeyboardKey.keyA) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowLeft)) {
      dx -= 1;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.keyD) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowRight)) {
      dx += 1;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.keyW) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowUp)) {
      dy -= 1;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.keyS) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowDown)) {
      dy += 1;
    }

    _game.setKeyboardDirection(Vector2(dx, dy));
    _game.setSprinting(
      _pressedKeys.contains(LogicalKeyboardKey.shiftLeft) ||
          _pressedKeys.contains(LogicalKeyboardKey.shiftRight),
    );
  }

  void _togglePause() {
    if (_showCoachmarks) return;
    setState(() {
      _isPaused = !_isPaused;
      if (_isPaused) {
        _game.resetControlsBeforeModal();
        _game.saveCurrentProgress(silent: true);
        _game.pauseEngine();
      } else {
        _game.resumeEngine();
      }
    });
  }

  Future<void> _saveAndExitToMenu() async {
    await _game.saveCurrentProgress(silent: true);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildVitalsCard(HudSnapshot hud, double xpRatio, {double? width}) {
    return Container(
      key: _vitalsCardKey,
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0A111E).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black87, blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: _openCharacterStats,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'LV.${hud.level} • ${hud.gold}G',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.accentGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'XP ${hud.xp}/${hud.xpToNextLevel}',
                  style: const TextStyle(
                    color: Color(0xFF7DD3FC),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: xpRatio,
              minHeight: 3.5,
              backgroundColor: Colors.white12,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFFC084FC)),
            ),
          ),
          const SizedBox(height: 6),
          _VitalBar(
            icon: Icons.favorite,
            label: 'HP',
            value: hud.health,
            max: hud.maxHealth,
            color: const Color(0xFFEF4444),
          ),
          const SizedBox(height: 5),
          _VitalBar(
            icon: Icons.bolt,
            label: 'STM',
            value: hud.stamina,
            max: hud.maxStamina,
            color: const Color(0xFF22D3EE),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: _VitalBar(
                  icon: Icons.hourglass_bottom,
                  label: 'HNG',
                  value: hud.hunger,
                  max: hud.maxHunger,
                  color: const Color(0xFFA855F7),
                  compact: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _VitalBar(
                  icon: Icons.water_drop,
                  label: 'THR',
                  value: hud.thirst,
                  max: hud.maxThirst,
                  color: const Color(0xFF38BDF8),
                  compact: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClockPill(HudSnapshot hud) {
    final Color fpsColor = hud.fps >= 50
        ? AppTheme.staminaGreen
        : (hud.fps >= 30 ? AppTheme.hungerAmber : AppTheme.healthRed);

    return Container(
      key: _clockBarKey,
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF0A111E).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accentGold, width: 1.3),
        boxShadow: const [
          BoxShadow(color: Colors.black87, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: fpsColor.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: fpsColor.withValues(alpha: 0.7)),
            ),
            child: Text(
              '${hud.fps} FPS',
              style: TextStyle(
                color: fpsColor,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 7),
          const Icon(Icons.wb_sunny, size: 14, color: AppTheme.accentGold),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              'Day ${hud.dayCount} | ${hud.clockText} | ${hud.weatherLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<bool>(
            valueListenable: SoundManager.instance.mutedNotifier,
            builder: (context, muted, _) {
              return InkWell(
                onTap: () => SoundManager.instance.toggleMute(),
                child: Icon(
                  muted ? Icons.volume_off : Icons.volume_up,
                  size: 17,
                  color: muted ? Colors.white38 : AppTheme.accentGold,
                ),
              );
            },
          ),
          const SizedBox(width: 7),
          InkWell(
            onTap: _openSettings,
            child: const Icon(Icons.settings,
                size: 17, color: AppTheme.accentGold),
          ),
          const SizedBox(width: 7),
          InkWell(
            onTap: _openCoachmarks,
            child: const Icon(Icons.help_outline,
                size: 17, color: AppTheme.accentGold),
          ),
          const SizedBox(width: 7),
          InkWell(
            onTap: _togglePause,
            child: const Icon(Icons.pause_circle_filled,
                size: 18, color: AppTheme.accentGold),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestPill(HudSnapshot hud, {double? width}) {
    if (hud.activeQuestTitle == null) return const SizedBox.shrink();
    return InkWell(
      onTap: _openQuests,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF0A111E).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hud.claimableQuestsCount > 0
                ? AppTheme.staminaGreen
                : AppTheme.accentGold.withValues(alpha: 0.75),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: width == null ? MainAxisSize.min : MainAxisSize.max,
          children: [
            Icon(
              Icons.menu_book,
              size: 14,
              color: hud.claimableQuestsCount > 0
                  ? AppTheme.staminaGreen
                  : AppTheme.accentGold,
            ),
            const SizedBox(width: 6),
            Flexible(
              fit: width == null ? FlexFit.loose : FlexFit.tight,
              child: Text(
                hud.activeQuestTitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              hud.claimableQuestsCount > 0
                  ? '${AppStrings.tr('claim_tag')} >'
                  : '${hud.activeQuestProgress ?? ''} >',
              style: TextStyle(
                color: hud.claimableQuestsCount > 0
                    ? AppTheme.staminaGreen
                    : AppTheme.accentGold,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompassPill(HudSnapshot hud) {
    return InkWell(
      onTap: _openQuests,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF0A111E).withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.70),
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hud.objectiveAngle != null)
              Transform.rotate(
                angle: hud.objectiveAngle! + pi * 0.5,
                child: const Icon(
                  Icons.navigation,
                  size: 13,
                  color: Color(0xFF38BDF8),
                ),
              )
            else
              const Icon(
                Icons.stars,
                size: 13,
                color: AppTheme.staminaGreen,
              ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                hud.objectiveLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (hud.objectiveAngle != null) ...[
              const SizedBox(width: 5),
              Text(
                '(${hud.objectiveDistanceMeters}m)',
                style: const TextStyle(
                  color: AppTheme.accentGold,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPendingKitBanner(HudSnapshot hud) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.panelDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.accentGold, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.touch_app, color: AppTheme.accentGold, size: 15),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              AppStrings.isHinglish
                  ? 'Zameen par tap karke ${hud.pendingKitName} lagayein'
                  : 'Tap on the ground to place ${hud.pendingKitName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _game.cancelPendingKitPlacement,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.healthRed.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.healthRed),
              ),
              child: Text(
                AppStrings.isHinglish ? 'RADD' : 'CANCEL',
                style: const TextStyle(
                  color: AppTheme.healthRed,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Collapsible Utility Menu Bar (BAG removed here since it is in the bottom Hotbar)
  Widget _buildCollapsibleDockAndHotbar(HudSnapshot hud,
      {required bool isNarrowPortrait}) {
    final List<Widget> chips = [
      _HudUtilityChip(
        icon: Icons.handyman,
        label: hud.availableStations.length > 1
            ? '${AppStrings.tr('craft')}* (C)'
            : '${AppStrings.tr('craft')} (C)',
        accent: const Color(0xFFFBBF24),
        onTap: _openCrafting,
      ),
      if (!hud.isInDungeon)
        _HudUtilityChip(
          icon: Icons.home_work,
          label: '${AppStrings.tr('build')} (B)',
          accent: const Color(0xFF38BDF8),
          onTap: _game.toggleBuildMode,
        ),
      _HudUtilityChip(
        icon: Icons.auto_stories,
        label: hud.claimableQuestsCount > 0
            ? '${AppStrings.tr('quests')} (${hud.claimableQuestsCount})'
            : '${AppStrings.tr('quests')} (L)',
        accent: hud.claimableQuestsCount > 0
            ? AppTheme.staminaGreen
            : const Color(0xFFC084FC),
        onTap: _openQuests,
      ),
      _HudUtilityChip(
        icon: Icons.shield,
        label: '${AppStrings.tr('hero')} (P)',
        accent: const Color(0xFF94A3B8),
        onTap: _openCharacterStats,
      ),
      if (hud.quickConsumableName != null)
        _HudUtilityChip(
          icon: Icons.water_drop,
          label:
              'USE ${hud.quickConsumableName!.split(' ').last.toUpperCase()} (${hud.quickConsumableCount})',
          accent: const Color(0xFF2DD4BF),
          onTap: _game.quickConsumeFirstEdible,
        ),
    ];

    Widget? activeUpperPanel;
    if (hud.pendingKitName != null) {
      activeUpperPanel = _buildPendingKitBanner(hud);
    } else if (hud.isBuildMode) {
      activeUpperPanel = _BuildBlueprintBar(
        selected: hud.selectedBlueprint,
        inventory: _game.inventory,
        canDemolish: hud.canDemolishNearby,
        onSelect: _game.selectBlueprint,
        onDemolish: _game.demolishNearestPlayerStructure,
        onClose: _game.toggleBuildMode,
      );
    } else if (_isBottomBarExpanded) {
      activeUpperPanel = isNarrowPortrait
          ? Wrap(
              spacing: 5,
              runSpacing: 5,
              alignment: WrapAlignment.center,
              children: chips,
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: chips
                    .map((c) => Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: c,
                        ))
                    .toList(),
              ),
            );
    }

    final double slotSize = isNarrowPortrait ? 38.0 : 42.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hud.pendingKitName == null && !hud.isBuildMode)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: InkWell(
              onTap: () =>
                  setState(() => _isBottomBarExpanded = !_isBottomBarExpanded),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 2.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A111E).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppTheme.borderGold.withValues(alpha: 0.7)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isBottomBarExpanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_up,
                      size: 14,
                      color: AppTheme.accentGold,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      _isBottomBarExpanded ? 'HIDE MENU' : 'SHOW MENU',
                      style: const TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        if (activeUpperPanel != null) ...[
          activeUpperPanel,
          const SizedBox(height: 6),
        ],

        // Boxed 6-Slot Weapon & Placeable Item Hotbar + Bag Button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF0A111E).withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.accentGold, width: 1.4),
            boxShadow: const [
              BoxShadow(
                color: Colors.black87,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...hud.hotbarSlots.map((slot) {
                final Color borderColor = slot.isSelected
                    ? (slot.isPlaceable
                        ? AppTheme.staminaGreen
                        : AppTheme.accentGold)
                    : Colors.white24;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: GestureDetector(
                    onTap: () => _game.selectHotbarSlot(slot.index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: slotSize,
                      height: slotSize,
                      decoration: BoxDecoration(
                        color: slot.isSelected
                            ? borderColor.withValues(alpha: 0.22)
                            : Colors.black45,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: borderColor,
                          width: slot.isSelected ? 2.0 : 1.1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          if (slot.itemId != null)
                            Center(
                              child: ItemArtworkWidget(
                                itemId: slot.itemId!,
                                size: slotSize * 0.64,
                              ),
                            ),
                          Positioned(
                            left: 3,
                            top: 2,
                            child: Text(
                              '${slot.index + 1}',
                              style: TextStyle(
                                color: slot.isSelected
                                    ? AppTheme.accentGold
                                    : Colors.white38,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (slot.isPlaceable && slot.itemId != null)
                            const Positioned(
                              right: 2,
                              top: 2,
                              child: Icon(
                                Icons.add_location_alt,
                                size: 9,
                                color: AppTheme.staminaGreen,
                              ),
                            ),
                          if (slot.quantity > 1)
                            Positioned(
                              right: 3,
                              bottom: 1.5,
                              child: Text(
                                '${slot.quantity}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  shadows: [
                                    Shadow(
                                        color: Colors.black, blurRadius: 3),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(width: 3),
              GestureDetector(
                onTap: _openInventory,
                child: Container(
                  width: slotSize * 0.85,
                  height: slotSize,
                  decoration: BoxDecoration(
                    color: AppTheme.accentGold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppTheme.borderGold),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.backpack,
                          size: 14, color: AppTheme.accentGold),
                      Text(
                        'BAG',
                        style: TextStyle(
                          color: AppTheme.accentGold,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDiamondCombatCluster(
    HudSnapshot hud, {
    required double secondarySize,
    required double primarySize,
  }) {
    final double padW = primarySize + secondarySize * 2 + 12.0;
    final double padH = secondarySize * 2 + primarySize * 0.45 + 12.0;
    final double midX = (padW - secondarySize) * 0.44;
    final bool isPlacing = hud.isBuildMode || hud.pendingKitName != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (hud.contextActionLabel != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: isPlacing
                    ? (hud.canBuildCurrent
                        ? AppTheme.staminaGreen
                        : AppTheme.healthRed)
                    : AppTheme.accentGold,
                foregroundColor:
                    isPlacing && !hud.canBuildCurrent ? Colors.white : Colors.black,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: _game.triggerInteract,
              icon: Icon(
                  isPlacing ? Icons.add_home_work : Icons.touch_app, size: 15),
              label: Text(
                isPlacing && !hud.canBuildCurrent
                    ? (hud.buildBlockedReason ?? 'Blocked')
                    : hud.contextActionLabel!,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        SizedBox(
          key: _actionButtonsKey,
          width: padW,
          height: padH,
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: midX,
                child: GestureDetector(
                  onTap: _game.triggerBowShot,
                  child: _ActionCircleButton(
                    icon: Icons.architecture,
                    label: '${AppStrings.tr('bow')} (${hud.arrowCount})',
                    color: AppTheme.accentGold,
                    size: secondarySize,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: (padH - secondarySize) * 0.5,
                child: GestureDetector(
                  onTap: _game.triggerDodge,
                  child: _ActionCircleButton(
                    icon: Icons.bolt,
                    label: AppStrings.tr('dodge'),
                    color: const Color(0xFF38BDF8),
                    size: secondarySize,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: midX,
                child: GestureDetector(
                  onTapDown: (_) => _game.setSprinting(true),
                  onTapUp: (_) => _game.setSprinting(false),
                  onTapCancel: () => _game.setSprinting(false),
                  child: _ActionCircleButton(
                    icon: Icons.directions_run,
                    label: AppStrings.tr('run'),
                    color: const Color(0xFF2DD4BF),
                    size: secondarySize,
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: (padH - primarySize) * 0.5,
                child: GestureDetector(
                  onTap: _game.triggerAttack,
                  child: _ActionCircleButton(
                    icon: isPlacing ? Icons.foundation : Icons.gavel,
                    label: isPlacing
                        ? AppStrings.tr('place')
                        : AppStrings.tr('strike'),
                    color: isPlacing
                        ? AppTheme.staminaGreen
                        : const Color(0xFFEF4444),
                    size: primarySize,
                    isPrimary: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<GameLanguage>(
      valueListenable: AppStrings.languageNotifier,
      builder: (context, _, __) {
        return KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _handleKeyEvent,
          child: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: GameWidget(game: _game),
                ),

                // Persistent Move Joystick Visual Ring + Coachmark Anchor
                Positioned(
                  left: 38,
                  bottom: 38,
                  child: IgnorePointer(
                    child: Container(
                      key: _joystickAnchorKey,
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),

                // Responsive SafeArea HUD
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final double screenW = constraints.maxWidth;
                      final bool isNarrowPortrait = screenW < 720;

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        child: ValueListenableBuilder<HudSnapshot?>(
                          valueListenable: _game.hudNotifier,
                          builder: (context, hud, _) {
                            if (hud == null) return const SizedBox.shrink();

                            final int tileX =
                                (hud.playerPos.x / GameConfig.tileSize).floor();
                            final int tileY =
                                (hud.playerPos.y / GameConfig.tileSize).floor();
                            final double xpRatio = hud.xpToNextLevel <= 0
                                ? 0
                                : (hud.xp / hud.xpToNextLevel).clamp(0.0, 1.0);

                            final Widget bottomDockAndHotbar =
                                _buildCollapsibleDockAndHotbar(
                              hud,
                              isNarrowPortrait: isNarrowPortrait,
                            );

                            if (isNarrowPortrait) {
                              final double bottomShelfOffset =
                                  hud.contextActionLabel != null ? 190.0 : 154.0;

                              return Stack(
                                children: [
                                  Positioned(
                                    top: 0,
                                    left: 0,
                                    right: 0,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: _buildVitalsCard(
                                                  hud, xpRatio),
                                            ),
                                            const SizedBox(width: 8),
                                            GestureDetector(
                                              onTap: _openWorldMap,
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                alignment: Alignment.topRight,
                                                child: Container(
                                                  key: _miniMapKey,
                                                  child: MiniMapWidget(
                                                    tileColors: _game
                                                        .sampleMiniMapColors(9),
                                                    facingAngle:
                                                        hud.facingAngle,
                                                    biomeName: hud.biomeName,
                                                    tileX: tileX,
                                                    tileY: tileY,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 5,
                                          alignment: WrapAlignment.center,
                                          children: [
                                            _buildClockPill(hud),
                                            _buildQuestPill(hud),
                                            _buildCompassPill(hud),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: bottomShelfOffset,
                                    child: Center(child: bottomDockAndHotbar),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 18,
                                    child: _buildDiamondCombatCluster(
                                      hud,
                                      secondarySize: 44,
                                      primarySize: 56,
                                    ),
                                  ),
                                  if (hud.isPlayerDead) _buildDeathModal(),
                                ],
                              );
                            }

                            // LANDSCAPE / WIDE SCREEN LAYOUT
                            const double leftVitalsW = 225.0;
                            const double rightMapReserve = 152.0;
                            const double leftJoystickZone = 134.0;
                            const double secondaryBtn = 50.0;
                            const double primaryBtn = 66.0;
                            const double diamondClusterW =
                                primaryBtn + secondaryBtn * 2 + 18.0;

                            return Stack(
                              children: [
                                Positioned(
                                  left: 0,
                                  top: 0,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildVitalsCard(hud, xpRatio,
                                          width: leftVitalsW),
                                      if (hud.activeQuestTitle != null) ...[
                                        const SizedBox(height: 6),
                                        _buildQuestPill(hud,
                                            width: leftVitalsW),
                                      ],
                                    ],
                                  ),
                                ),
                                Positioned(
                                  left: leftVitalsW + 8,
                                  right: rightMapReserve,
                                  top: 0,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildClockPill(hud),
                                      const SizedBox(height: 5),
                                      _buildCompassPill(hud),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: GestureDetector(
                                    onTap: _openWorldMap,
                                    child: Container(
                                      key: _miniMapKey,
                                      child: MiniMapWidget(
                                        tileColors:
                                            _game.sampleMiniMapColors(11),
                                        facingAngle: hud.facingAngle,
                                        biomeName: hud.biomeName,
                                        tileX: tileX,
                                        tileY: tileY,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: leftJoystickZone,
                                  right: diamondClusterW,
                                  bottom: 8,
                                  child: Center(child: bottomDockAndHotbar),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 22,
                                  child: _buildDiamondCombatCluster(
                                    hud,
                                    secondarySize: secondaryBtn,
                                    primarySize: primaryBtn,
                                  ),
                                ),
                                if (hud.isPlayerDead) _buildDeathModal(),
                              ],
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),

                // World Event Toast Banner
                ValueListenableBuilder<String?>(
                  valueListenable: _game.toastNotifier,
                  builder: (context, msg, _) {
                    if (msg == null) return const SizedBox.shrink();
                    return Align(
                      alignment: Alignment.center,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 110),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 20),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.panelDark,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.accentGold),
                          ),
                          child: Text(
                            msg,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppTheme.accentGold,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // In-Place Spotlight Coachmark Walkthrough
                if (_showCoachmarks)
                  CoachmarkTutorialOverlay(
                    targets: _buildTutorialTargets(),
                    onComplete: _completeCoachmarks,
                  ),

                // Pause Modal Overlay
                if (_isPaused)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.72),
                      child: Center(
                        child: Container(
                          width: 310,
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppTheme.bgDark,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: AppTheme.accentGold, width: 1.5),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppStrings.tr('paused'),
                                style: const TextStyle(
                                  color: AppTheme.accentGold,
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${AppStrings.tr('slot_label')} ${widget.saveSlot + 1}  •  ${widget.worldName}  •  Seed: ${widget.worldSeed}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 11),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.accentGold,
                                    foregroundColor: Colors.black,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 11),
                                  ),
                                  onPressed: _togglePause,
                                  child: Text(
                                    AppStrings.tr('resume'),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.staminaGreen,
                                    side: const BorderSide(
                                        color: AppTheme.staminaGreen),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                  ),
                                  onPressed: () {
                                    _game.saveCurrentProgress();
                                    _togglePause();
                                  },
                                  icon: const Icon(Icons.save, size: 17),
                                  label: Text(AppStrings.tr('save_game')),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.accentGold,
                                    side: const BorderSide(
                                        color: AppTheme.borderGold),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                  ),
                                  onPressed: _openSettings,
                                  icon: const Icon(Icons.settings, size: 17),
                                  label: Text(AppStrings.tr('settings')),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side:
                                        const BorderSide(color: Colors.white30),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                  ),
                                  onPressed: _saveAndExitToMenu,
                                  child: Text(AppStrings.tr('exit_menu')),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDeathModal() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.78),
        child: Center(
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppTheme.bgDark,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.healthRed, width: 1.8),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.dangerous, color: AppTheme.healthRed, size: 42),
                const SizedBox(height: 10),
                Text(
                  AppStrings.tr('defeated_title'),
                  style: const TextStyle(
                    color: AppTheme.healthRed,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.tr('defeated_desc'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentGold,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _game.respawnPlayer,
                    child: Text(
                      AppStrings.tr('respawn_btn'),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BuildBlueprintBar extends StatelessWidget {
  final BuildableType selected;
  final dynamic inventory;
  final bool canDemolish;
  final void Function(BuildableType type) onSelect;
  final VoidCallback onDemolish;
  final VoidCallback onClose;

  const _BuildBlueprintBar({
    required this.selected,
    required this.inventory,
    required this.canDemolish,
    required this.onSelect,
    required this.onDemolish,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final BlueprintSpec activeSpec = BuildingSystem.getSpec(selected);
    final String costText = activeSpec.cost.entries
        .map((e) => '${ItemCatalog.get(e.key).name}: ${e.value}')
        .join(' • ');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.panelDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.thirstBlue, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.touch_app, color: AppTheme.thirstBlue, size: 13),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${activeSpec.name} ($costText) • Tap map to place',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.accentGold,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (canDemolish)
                InkWell(
                  onTap: onDemolish,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      AppStrings.tr('demolish_btn'),
                      style: const TextStyle(
                        color: AppTheme.healthRed,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              InkWell(
                onTap: onClose,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: BuildingSystem.blueprints.map((spec) {
                final bool isSel = spec.type == selected;
                final bool affordable =
                    BuildingSystem.canAfford(spec, inventory);
                return Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: InkWell(
                    onTap: () => onSelect(spec.type),
                    borderRadius: BorderRadius.circular(9),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSel
                            ? AppTheme.thirstBlue.withValues(alpha: 0.28)
                            : Colors.black38,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: isSel
                              ? AppTheme.thirstBlue
                              : (affordable ? Colors.white24 : Colors.white10),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            spec.icon,
                            size: 13,
                            color: affordable ? spec.color : Colors.white30,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            spec.name,
                            style: TextStyle(
                              color: affordable ? Colors.white : Colors.white38,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _HudUtilityChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _HudUtilityChip({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF0A111E).withValues(alpha: 0.90),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent, width: 1.4),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.22),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accent, size: 13.5),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VitalBar extends StatelessWidget {
  final IconData icon;
  final String label;
  final double value;
  final double max;
  final Color color;
  final bool compact;

  const _VitalBar({
    required this.icon,
    required this.label,
    required this.value,
    required this.max,
    required this.color,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final double ratio = max <= 0 ? 0 : (value / max).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 10.5, color: color),
                const SizedBox(width: 3),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (!compact)
              Text(
                '${value.ceil()}/${max.ceil()}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: compact ? 4.5 : 6,
            backgroundColor: Colors.white12,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _ActionCircleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final double size;
  final bool isPrimary;

  const _ActionCircleButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.size,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: isPrimary ? 0.55 : 0.30),
            const Color(0xFF0A111E).withValues(alpha: 0.92),
          ],
          stops: const [0.0, 0.85],
        ),
        border: Border.all(color: color, width: isPrimary ? 2.6 : 2.0),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isPrimary ? 0.55 : 0.32),
            blurRadius: isPrimary ? 14 : 8,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: size * 0.36),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.145,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}