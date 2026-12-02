import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/palette.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart';
import '../ai/enemy_ai_system.dart';
import '../assets/game_sprite_bank.dart';
import '../audio/sound_manager.dart';
import '../core/config/game_config.dart';
import '../core/config/item_catalog.dart';
import '../l10n/app_strings.dart';
import '../models/aether_rift.dart';
import '../models/biome_type.dart';
import '../models/damage_popup.dart';
import '../models/dungeon_instance.dart';
import '../models/enemy_model.dart';
import '../models/item_model.dart';
import '../models/loot_drop.dart';
import '../models/npc_model.dart';
import '../models/player_state.dart';
import '../models/projectile.dart';
import '../models/quest_model.dart';
import '../models/world_prop.dart';
import '../persistence/save_system.dart';
import '../systems/building_system.dart';
import '../systems/crafting_system.dart';
import '../systems/inventory_manager.dart';
import '../systems/quest_manager.dart';
import '../world/chunk_manager.dart';
import '../world/dungeon_generator.dart';
import '../world/environment_controller.dart';
import 'components/aether_rift_layer_component.dart';
import 'components/build_preview_component.dart';
import 'components/chunk_layer_component.dart';
import 'components/combat_fx_component.dart';
import 'components/enemy_layer_component.dart';
import 'components/loot_layer_component.dart';
import 'components/npc_layer_component.dart';
import 'components/player_component.dart';
import 'components/projectile_layer_component.dart';
import 'components/weather_overlay_component.dart';

class HotbarSlotSnapshot {
  final int index;
  final String? itemId;
  final String? itemName;
  final int quantity;
  final bool isSelected;
  final bool isWeaponOrTool;
  final bool isPlaceable;

  const HotbarSlotSnapshot({
    required this.index,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.isSelected,
    required this.isWeaponOrTool,
    required this.isPlaceable,
  });
}

class HudSnapshot {
  final int fps;
  final double health;
  final double maxHealth;
  final double stamina;
  final double maxStamina;
  final double hunger;
  final double maxHunger;
  final double thirst;
  final double maxThirst;
  final int level;
  final int xp;
  final int xpToNextLevel;
  final int gold;
  final int dayCount;
  final String clockText;
  final String weatherLabel;
  final String biomeName;
  final Vector2 playerPos;
  final double facingAngle;
  final int activeChunks;
  final String? contextActionLabel;
  final String equippedToolName;
  final double? equippedDurabilityRatio;
  final String? quickConsumableName;
  final int quickConsumableCount;
  final int arrowCount;
  final bool hasBow;
  final Set<CraftingStation> availableStations;
  final bool isPlayerDead;
  final bool isBuildMode;
  final String? pendingKitName;
  final BuildableType selectedBlueprint;
  final bool canBuildCurrent;
  final String? buildBlockedReason;
  final bool canDemolishNearby;
  final bool isInDungeon;
  final String? activeQuestTitle;
  final String? activeQuestProgress;
  final int claimableQuestsCount;
  final String objectiveLabel;
  final double? objectiveAngle;
  final int objectiveDistanceMeters;
  final List<HotbarSlotSnapshot> hotbarSlots;
  final int? selectedHotbarIndex;

  const HudSnapshot({
    required this.fps,
    required this.health,
    required this.maxHealth,
    required this.stamina,
    required this.maxStamina,
    required this.hunger,
    required this.maxHunger,
    required this.thirst,
    required this.maxThirst,
    required this.level,
    required this.xp,
    required this.xpToNextLevel,
    required this.gold,
    required this.dayCount,
    required this.clockText,
    required this.weatherLabel,
    required this.biomeName,
    required this.playerPos,
    required this.facingAngle,
    required this.activeChunks,
    required this.contextActionLabel,
    required this.equippedToolName,
    required this.equippedDurabilityRatio,
    required this.quickConsumableName,
    required this.quickConsumableCount,
    required this.arrowCount,
    required this.hasBow,
    required this.availableStations,
    required this.isPlayerDead,
    required this.isBuildMode,
    required this.pendingKitName,
    required this.selectedBlueprint,
    required this.canBuildCurrent,
    required this.buildBlockedReason,
    required this.canDemolishNearby,
    required this.isInDungeon,
    required this.activeQuestTitle,
    required this.activeQuestProgress,
    required this.claimableQuestsCount,
    required this.objectiveLabel,
    required this.objectiveAngle,
    required this.objectiveDistanceMeters,
    required this.hotbarSlots,
    required this.selectedHotbarIndex,
  });
}

class InfiniteRealmsGame extends FlameGame with TapCallbacks, DragCallbacks {
  final int saveSlot;
  final int worldSeed;
  final String worldName;
  final bool loadFromSave;

  late final ChunkManager chunkManager;
  late final EnvironmentController environment;
  late final PlayerState playerState;
  late final InventoryManager inventory;
  late final QuestManager questManager;
  late final EnemyAiSystem enemyAi;
  late final PlayerComponent playerComponent;
  late final BuildPreviewComponent buildPreview;
  late final JoystickComponent joystick;

  final List<LootDrop> lootDrops = [];
  final List<ProjectileEntity> projectiles = [];
  final List<DamagePopup> damagePopups = [];
  final List<NpcEntity> npcs = [];
  final List<AetherRift> aetherRifts = [];
  final List<WorldProp> playerBuiltStructures = [];
  final Set<String> openedChestIds = {};
  final List<EnemyEntity> _savedOverworldEnemies = [];
  final Random _rng = Random();

  final ValueNotifier<HudSnapshot?> hudNotifier =
      ValueNotifier<HudSnapshot?>(null);
  final ValueNotifier<String?> toastNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<WorldProp?> openChestNotifier =
      ValueNotifier<WorldProp?>(null);
  final ValueNotifier<NpcEntity?> activeNpcNotifier =
      ValueNotifier<NpcEntity?>(null);

  Vector2 _keyboardDirection = Vector2.zero();
  double _hudSyncTimer = 0.0;
  double _bowCooldown = 0.0;
  double _riftSpawnTimer = 0.0;
  double _smoothedFps = 60.0;

  bool isBuildMode = false;
  BuildableType selectedBlueprint = BuildableType.woodenWall;
  Vector2? _touchBuildTarget;
  String? _pendingKitPropType;
  String? _pendingKitItemId;
  String? _pendingKitName;
  int? _pendingKitHotbarIndex;
  int? selectedHotbarIndex = 0;

  static const int hotbarCount = 6;
  static const double _maxTouchBuildRange = 240.0;

  InfiniteRealmsGame({
    this.saveSlot = 0,
    required this.worldSeed,
    this.worldName = 'Aethelgard',
    this.loadFromSave = false,
  });

  bool get _hi => AppStrings.isHinglish;

  @override
  Color backgroundColor() => const Color(0xFF0E1726);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await SoundManager.instance.initialize();
    SoundManager.instance.startBgm();

    chunkManager = ChunkManager(worldSeed);
    environment = EnvironmentController(worldSeed);
    playerState = PlayerState(position: Vector2.zero());
    inventory = InventoryManager()..loadStarterLoadout();
    inventory.syncPlayerMaxStats(playerState);
    questManager = QuestManager();
    enemyAi = EnemyAiSystem(worldSeed);

    chunkManager.updateAround(playerState.position);

    if (loadFromSave) {
      await SaveSystem.restoreIntoGame(
        slotIndex: saveSlot,
        playerState: playerState,
        inventory: inventory,
        questManager: questManager,
        environment: environment,
        chunkManager: chunkManager,
        playerBuiltStructuresOut: playerBuiltStructures,
        openedChestIdsOut: openedChestIds,
      );
    }

    _spawnInitialNpcs();
    _spawnInitialAetherRift();

    world.add(ChunkLayerComponent(chunkManager));
    world.add(AetherRiftLayerComponent(aetherRifts));
    world.add(LootLayerComponent(lootDrops));
    world.add(NpcLayerComponent(npcs));
    world.add(EnemyLayerComponent(enemyAi.enemies));
    world.add(ProjectileLayerComponent(projectiles));

    buildPreview = BuildPreviewComponent();
    world.add(buildPreview);

    playerComponent = PlayerComponent(
      state: playerState,
      chunkManager: chunkManager,
      inventory: inventory,
      onSwingHitCheck: _handleMeleeStrike,
      onDodgeTriggered: () => SoundManager.instance.playSfx(GameSound.dodge),
    );
    world.add(playerComponent);
    world.add(CombatFxComponent(damagePopups));

    camera.follow(playerComponent);
    camera.viewport.add(WeatherOverlayComponent(environment));

    final ui.Image? joyBaseImg =
        GameSpriteBank.instance.getSprite('ui_joystick_base');
    final ui.Image? joyKnobImg =
        GameSpriteBank.instance.getSprite('ui_joystick_knob');

    joystick = JoystickComponent(
      knob: joyKnobImg != null
          ? SpriteComponent(
              sprite: Sprite(joyKnobImg),
              size: Vector2.all(38),
            )
          : CircleComponent(
              radius: 19,
              paint: BasicPalette.white.withAlpha(220).paint(),
            ),
      background: joyBaseImg != null
          ? SpriteComponent(
              sprite: Sprite(joyBaseImg),
              size: Vector2.all(88),
            )
          : CircleComponent(
              radius: 44,
              paint: BasicPalette.white.withAlpha(65).paint(),
            ),
      margin: const EdgeInsets.only(left: 38, bottom: 38),
      priority: 200,
    );
    camera.viewport.add(joystick);

    _emitHudSnapshot();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) {
      joystick.priority = 200;
      joystick.knob?.position.setZero();
    }
  }

  /// Resets joystick state before opening modal screens so it never gets stuck
  /// or disappears after returning from Bag/Craft/Shop.
  void resetControlsBeforeModal() {
    _keyboardDirection.setZero();
    playerComponent.moveInput.setZero();
    playerComponent.sprintInput = false;
    joystick.knob?.position.setZero();
  }

  static bool _isItemWeaponOrTool(ItemDefinition def) {
    return def.attackDamage > 0 ||
        def.id.contains('sword') ||
        def.id.contains('axe') ||
        def.id.contains('pickaxe') ||
        def.id.contains('bow') ||
        def.id.contains('rod');
  }

  static bool _isItemPlaceable(ItemDefinition def) {
    return def.placeablePropType != null ||
        def.id == 'wood' ||
        def.id == 'stone';
  }

  /// Selects a slot in the bottom 6-slot Hotbar:
  /// - Weapon/Tool: equips immediately as active main-hand weapon/tool.
  /// - Placeable item/kit: activates touch-to-place mode on the map.
  /// - Consumable: uses 1 item when tapped while selected (or readies it).
  void selectHotbarSlot(int index) {
    if (index < 0 || index >= hotbarCount) return;

    final bool wasAlreadySelected = selectedHotbarIndex == index;
    selectedHotbarIndex = index;

    if (_pendingKitPropType != null) {
      _clearPendingKitWithoutRefund();
    }
    if (isBuildMode) {
      isBuildMode = false;
      _touchBuildTarget = null;
      buildPreview.isActive = false;
    }

    final InventoryItem? slotItem =
        index < inventory.slots.length ? inventory.slots[index] : null;
    if (slotItem == null) {
      _emitHudSnapshot();
      return;
    }

    final ItemDefinition def = ItemCatalog.get(slotItem.itemId);

    // 1. Placeable kit or material (wood -> wooden wall, stone -> stone wall)
    if (def.placeablePropType != null) {
      if (chunkManager.isInDungeon) {
        showToast(_hi
            ? 'Gufa ke andar nahi laga sakte!'
            : 'Cannot place items inside caverns');
        _emitHudSnapshot();
        return;
      }
      _pendingKitPropType = def.placeablePropType;
      _pendingKitItemId = def.id;
      _pendingKitName = def.name;
      _pendingKitHotbarIndex = index;
      _touchBuildTarget = playerState.position +
          Vector2(cos(playerState.facingAngle), sin(playerState.facingAngle)) *
              48.0;
      _syncBuildPreview();
      showToast(_hi
          ? 'Zameen par tap karke ${def.name} lagayein!'
          : 'Tap on the ground to place ${def.name}!');
      _emitHudSnapshot();
      return;
    }

    if (def.id == 'wood' || def.id == 'stone') {
      if (!chunkManager.isInDungeon) {
        selectedBlueprint = def.id == 'stone'
            ? BuildableType.stoneWall
            : BuildableType.woodenWall;
        isBuildMode = true;
        _touchBuildTarget = playerState.position +
            Vector2(cos(playerState.facingAngle),
                    sin(playerState.facingAngle)) *
                48.0;
        _syncBuildPreview();
        showToast(_hi
            ? 'Zameen par tap karke ${BuildingSystem.getSpec(selectedBlueprint).name} lagayein!'
            : 'Tap map to place ${BuildingSystem.getSpec(selectedBlueprint).name}');
      }
      _emitHudSnapshot();
      return;
    }

    // 2. Weapon / Tool -> Equip into Main Hand
    if (_isItemWeaponOrTool(def)) {
      final InventoryActionResult res =
          inventory.activateSlot(index, playerState);
      SoundManager.instance.playSfx(GameSound.pickup);
      showToast(res.message);
      _emitHudSnapshot();
      return;
    }

    // 3. Consumable -> Tap once to select, tap again (or tap USE) to consume
    if (wasAlreadySelected) {
      final InventoryActionResult res =
          inventory.activateSlot(index, playerState);
      if (res.success) {
        SoundManager.instance.playSfx(GameSound.pickup);
      }
      showToast(res.message);
    } else {
      showToast(_hi
          ? '${def.name} chuna gaya — use karne ke liye dobara tap karein'
          : 'Selected ${def.name} — tap again to use');
    }
    _emitHudSnapshot();
  }

  void _clearPendingKitWithoutRefund() {
    _pendingKitPropType = null;
    _pendingKitItemId = null;
    _pendingKitName = null;
    _pendingKitHotbarIndex = null;
    _touchBuildTarget = null;
    buildPreview.isActive = isBuildMode;
  }

  @override
  void onTapUp(TapUpEvent event) {
    super.onTapUp(event);
    if (!playerState.isAlive) return;

    final Vector2 worldPos = camera.globalToLocal(event.localPosition);

    if (_pendingKitPropType != null) {
      _aimBuildCursorAt(worldPos);
      _confirmPendingKitPlacement();
      return;
    }

    if (isBuildMode) {
      _aimBuildCursorAt(worldPos);
      confirmBuildPlacement();
    }
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (!playerState.isAlive) return;

    if (_pendingKitPropType != null || isBuildMode) {
      final Vector2 worldPos = camera.globalToLocal(event.localEndPosition);
      _aimBuildCursorAt(worldPos);
      _emitHudSnapshot();
    }
  }

  void _aimBuildCursorAt(Vector2 worldPos) {
    _touchBuildTarget = worldPos.clone();
    final Vector2 toTarget = worldPos - playerState.position;
    if (toTarget.length2 > 1.0) {
      playerState.facingAngle = atan2(toTarget.y, toTarget.x);
    }
    _syncBuildPreview();
  }

  void _spawnInitialAetherRift() {
    final Vector2 riftPos = Vector2(360, -290);
    if (chunkManager.getBiomeAtWorldPos(riftPos).isWalkable) {
      aetherRifts.add(
        AetherRift(
          id: 'rift_initial',
          name: 'Astral Aether Rift',
          position: riftPos,
        ),
      );
    }
  }

  void _updateAetherRifts(double dt) {
    if (chunkManager.isInDungeon) return;

    _riftSpawnTimer += dt;
    if (_riftSpawnTimer >= 25.0) {
      _riftSpawnTimer = 0.0;
      if (aetherRifts.where((r) => !r.isCleared).length < 2) {
        final double angle = _rng.nextDouble() * pi * 2;
        final Vector2 pos =
            playerState.position + Vector2(cos(angle), sin(angle)) * 540.0;
        if (chunkManager.getBiomeAtWorldPos(pos).isWalkable &&
            chunkManager.canMoveTo(pos, 24.0)) {
          aetherRifts.add(
            AetherRift(
              id: 'rift_${DateTime.now().microsecondsSinceEpoch}',
              name: 'Astral Aether Rift',
              position: pos,
              animPhase: _rng.nextDouble() * 6.0,
            ),
          );
          showToast(_hi
              ? 'Ek naya Aether Rift khula hai! Compass follow karein.'
              : 'An Astral Aether Rift has opened nearby!');
        }
      }
    }

    for (final AetherRift rift in aetherRifts) {
      if (rift.isCleared) continue;

      final double dist = playerState.position.distanceTo(rift.position);
      if (!rift.isActivated && dist <= rift.radius && playerState.isAlive) {
        rift.isActivated = true;
        rift.currentWave = 1;
        rift.waveCooldown = 0.5;
        SoundManager.instance.playSfx(GameSound.bossRoar);
        showToast(_hi
            ? 'Aether Rift Shuru! Wave 1 ke dushmano ko harayein!'
            : 'Aether Rift Activated! Defeat the Rift Guardians!');
      }

      if (rift.isActivated) {
        final int nearbyRiftFoes = enemyAi.enemies
            .where((e) => e.isAlive && e.id.startsWith('riftfoe_${rift.id}'))
            .length;

        if (nearbyRiftFoes == 0) {
          if (rift.waveCooldown > 0) {
            rift.waveCooldown -= dt;
            if (rift.waveCooldown <= 0) {
              _spawnRiftWave(rift);
            }
          } else if (rift.currentWave < rift.maxWaves) {
            rift.currentWave++;
            rift.waveCooldown = 1.2;
          } else {
            rift.isCleared = true;
            SoundManager.instance.playSfx(GameSound.levelUp);
            playerState.gold += 60;
            playerState.grantXp(85);
            _dropItem(rift.position, 'aether_shard', 2);
            _dropItem(rift.position, 'gold_ore', 1);
            showToast(_hi
                ? 'Aether Rift Band Kar Diya! +2 Aether Shards & +60G!'
                : 'Aether Rift Sealed! +2 Aether Shards & +60G!');
          }
        }
      }
    }
  }

  void _spawnRiftWave(AetherRift rift) {
    final int count = 1 + rift.currentWave;
    final double scale = 1.0 + (playerState.level - 1) * 0.14;
    for (int i = 0; i < count; i++) {
      final double a = (i / count) * pi * 2 + 0.4;
      final Vector2 spawnPos = rift.position + Vector2(cos(a), sin(a)) * 68.0;
      enemyAi.enemies.add(
        EnemyEntity(
          id: 'riftfoe_${rift.id}_${rift.currentWave}_$i',
          species: EnemySpecies.forestBandit,
          name: 'Aether Rift Stalker',
          personality: EnemyPersonality.aggressivePack,
          isBoss: false,
          isRanged: i.isOdd,
          nocturnalSleeper: false,
          position: spawnPos,
          patrolWaypoints: [rift.position.clone()],
          radius: 15.0,
          maxHealth: 62 * scale,
          attackDamage: 13 * scale,
          armor: 5,
          moveSpeed: 132,
          visionRange: 300,
          hearingRange: 320,
          attackRange: i.isOdd ? 195 : 40,
          primaryColor: const Color(0xFF5A189A),
          accentColor: const Color(0xFF4CC9F0),
          xpReward: 32,
          goldReward: 14,
          lootTable: {'iron_arrow': 4},
        ),
      );
    }
  }

  Future<void> saveCurrentProgress({bool silent = false}) async {
    await SaveSystem.saveGame(
      slotIndex: saveSlot,
      worldSeed: worldSeed,
      worldName: worldName,
      playerState: playerState,
      inventory: inventory,
      questManager: questManager,
      environment: environment,
      playerBuiltStructures: playerBuiltStructures,
      openedChestIds: openedChestIds,
    );
    if (!silent) {
      showToast(AppStrings.tr('game_saved'));
    }
  }

  void _spawnInitialNpcs() {
    npcs.addAll([
      NpcEntity(
        id: 'npc_elder_thorne',
        name: 'Elder Thorne',
        title: AppStrings.tr('npc_elder_title'),
        role: NpcRole.storyElder,
        position: Vector2(-86, -68),
        cloakColor: const Color(0xFF3A0CA3),
        accentColor: const Color(0xFFF4C96B),
        dialogueLines: [
          AppStrings.tr('npc_elder_line1'),
          AppStrings.tr('npc_elder_line2'),
        ],
      ),
      NpcEntity(
        id: 'npc_merchant_mira',
        name: 'Caravan Master Mira',
        title: AppStrings.tr('npc_mira_title'),
        role: NpcRole.wanderingMerchant,
        position: Vector2(115, -52),
        cloakColor: const Color(0xFF006D77),
        accentColor: const Color(0xFF4CC9F0),
        dialogueLines: [
          AppStrings.tr('npc_mira_line1'),
        ],
        shopItemIds: const [
          'iron_arrow',
          'healing_salve',
          'cooked_fish',
          'waterskin_full',
          'stone_axe',
          'stone_pickaxe',
          'fishing_rod',
          'iron_sword',
          'hunter_bow',
          'leather_tunic',
        ],
      ),
      NpcEntity(
        id: 'npc_ranger_kael',
        name: 'Ranger Kael',
        title: AppStrings.tr('npc_kael_title'),
        role: NpcRole.rangerScout,
        position: Vector2(42, 128),
        cloakColor: const Color(0xFF2D6A4F),
        accentColor: const Color(0xFF95D5B2),
        dialogueLines: [
          AppStrings.tr('npc_kael_line1'),
        ],
      ),
    ]);
  }

  NpcEntity? _findNearestNpc(Vector2 origin, double maxRange) {
    if (chunkManager.isInDungeon) return null;
    NpcEntity? best;
    double bestSq = maxRange * maxRange;
    for (final NpcEntity npc in npcs) {
      final double dSq = origin.distanceToSquared(npc.position);
      if (dSq < bestSq) {
        bestSq = dSq;
        best = npc;
      }
    }
    return best;
  }

  void setKeyboardDirection(Vector2 dir) {
    _keyboardDirection = dir;
  }

  void setSprinting(bool sprinting) {
    playerComponent.sprintInput = sprinting;
  }

  void triggerDodge() {
    playerComponent.triggerDodge();
  }

  void triggerAttack() {
    if (_pendingKitPropType != null) {
      _confirmPendingKitPlacement();
      return;
    }
    if (isBuildMode) {
      confirmBuildPlacement();
      return;
    }
    playerComponent.triggerAttack();
  }

  void toggleBuildMode() {
    if (chunkManager.isInDungeon) {
      showToast(_hi
          ? 'Gufa ke andar ghar nahi bana sakte!'
          : 'Base building is disabled inside caverns');
      return;
    }
    if (_pendingKitPropType != null) {
      cancelPendingKitPlacement();
    }
    isBuildMode = !isBuildMode;
    _touchBuildTarget = null;
    buildPreview.isActive = isBuildMode;
    if (isBuildMode) {
      _syncBuildPreview();
      showToast(_hi
          ? 'Build Mode ON — Zameen par kahin bhi tap karke lagayein!'
          : 'Build Mode ON — Tap anywhere on the ground to place!');
    } else {
      showToast(_hi ? 'Build Mode Band' : 'Build Mode OFF');
    }
    _emitHudSnapshot();
  }

  void selectBlueprint(BuildableType type) {
    selectedBlueprint = type;
    if (_pendingKitPropType != null) {
      cancelPendingKitPlacement();
    }
    if (!isBuildMode && !chunkManager.isInDungeon) {
      isBuildMode = true;
      _touchBuildTarget = null;
      buildPreview.isActive = true;
    }
    _syncBuildPreview();
    _emitHudSnapshot();
  }

  PlacementValidation _validateAtPoint({
    required BlueprintSpec spec,
    required Vector2 rawPoint,
    required bool checkCost,
  }) {
    if (chunkManager.isInDungeon) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: rawPoint.clone(),
        blockedReason: _hi ? 'Gufa mein mana hai' : 'Cannot build in caverns',
      );
    }

    const double ts = GameConfig.tileSize;
    final Vector2 snapped = Vector2(
      (rawPoint.x / ts).floor() * ts + ts * 0.5,
      (rawPoint.y / ts).floor() * ts + ts * 0.5,
    );

    final double dist = snapped.distanceTo(playerState.position);
    if (dist > _maxTouchBuildRange) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason:
            _hi ? 'Bahut door hai — paas tap karein' : 'Too far — tap closer',
      );
    }

    if (dist < 22.0) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason:
            _hi ? 'Player ke upar nahi laga sakte' : 'Too close to hero',
      );
    }

    if (!chunkManager.getBiomeAtWorldPos(snapped).isWalkable) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason:
            _hi ? 'Paani par nahi bana sakte' : 'Cannot build on water',
      );
    }

    final WorldProp? existing = chunkManager.findNearestProp(snapped, 24.0);
    if (existing != null && !existing.isDestroyed) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason: _hi ? 'Yeh jagah bhari hui hai' : 'Blocked by obstacle',
      );
    }

    if (checkCost && !BuildingSystem.canAfford(spec, inventory)) {
      return PlacementValidation(
        isValid: false,
        snappedPosition: snapped,
        blockedReason: _hi ? 'Saaman kam hai' : 'Missing materials',
      );
    }

    return PlacementValidation(
      isValid: true,
      snappedPosition: snapped,
    );
  }

  void confirmBuildPlacement() {
    if (!isBuildMode) return;
    _syncBuildPreview();
    final BlueprintSpec spec = BuildingSystem.getSpec(selectedBlueprint);
    final PlacementValidation? val = buildPreview.currentValidation;

    if (val == null || !val.isValid) {
      showToast(val?.blockedReason ??
          (_hi ? 'Yahan nahi bana sakte' : 'Cannot place structure here'));
      return;
    }

    final WorldProp? built = BuildingSystem.buildStructure(
      spec: spec,
      snappedPosition: val.snappedPosition,
      chunkManager: chunkManager,
      inventory: inventory,
    );

    if (built != null) {
      playerBuiltStructures.add(built);
      SoundManager.instance.playSfx(GameSound.craft);
      _spawnHitParticles(val.snappedPosition, spec.color);
      final String? qBanner =
          questManager.recordEvent(QuestObjectiveType.buildStructures, 1);
      showToast(qBanner ??
          (_hi ? '${spec.name} ban gaya!' : 'Constructed ${spec.name}!'));
      _syncBuildPreview();
      _emitHudSnapshot();
    }
  }

  void _confirmPendingKitPlacement() {
    final String? propType = _pendingKitPropType;
    final String? kitItemId = _pendingKitItemId;
    if (propType == null) return;

    _syncBuildPreview();
    final PlacementValidation? val = buildPreview.currentValidation;
    if (val == null || !val.isValid) {
      showToast(val?.blockedReason ??
          (_hi ? 'Yahan nahi laga sakte' : 'Cannot place item here'));
      return;
    }

    // Consume 1 kit from inventory / hotbar if still unconsumed
    if (_pendingKitHotbarIndex != null && kitItemId != null) {
      inventory.removeItem(kitItemId, 1);
    }

    final WorldProp? placed = chunkManager.placeStationProp(
      propTypeString: propType,
      position: val.snappedPosition,
    );
    if (placed != null) {
      playerBuiltStructures.add(placed);
      SoundManager.instance.playSfx(GameSound.craft);
      _spawnHitParticles(val.snappedPosition, const Color(0xFFF4C96B));
      questManager.recordEvent(QuestObjectiveType.buildStructures, 1);
      showToast(_hi
          ? '${placed.displayName} lag gaya!'
          : 'Placed ${placed.displayName}!');

      // Keep placement active if more of the same kit remain in the hotbar slot
      if (_pendingKitHotbarIndex != null &&
          kitItemId != null &&
          inventory.countOf(kitItemId) > 0) {
        _syncBuildPreview();
      } else {
        _clearPendingKitWithoutRefund();
      }
      _emitHudSnapshot();
    }
  }

  void cancelPendingKitPlacement() {
    if (_pendingKitHotbarIndex == null && _pendingKitItemId != null) {
      inventory.addItem(_pendingKitItemId!, quantity: 1);
    }
    _clearPendingKitWithoutRefund();
    showToast(_hi ? 'Placement radd kar diya' : 'Placement cancelled');
    _emitHudSnapshot();
  }

  void demolishNearestPlayerStructure() {
    final WorldProp? nearby =
        chunkManager.findNearestProp(playerState.position, 68.0);
    if (nearby == null || !nearby.isPlayerBuilt || nearby.isDestroyed) {
      showToast(_hi
          ? 'Todne ke liye paas mein koi structure nahi hai'
          : 'No player-built structure nearby to demolish');
      return;
    }

    nearby.health = 0;
    playerBuiltStructures.removeWhere((p) => p.id == nearby.id);

    for (final BlueprintSpec spec in BuildingSystem.blueprints) {
      if (spec.propType == nearby.type) {
        for (final MapEntry<String, int> entry in spec.cost.entries) {
          final int refund = (entry.value / 2).ceil();
          if (refund > 0) {
            _dropItem(nearby.position, entry.key, refund);
          }
        }
        break;
      }
    }
    SoundManager.instance.playSfx(GameSound.enemyDeath);
    _spawnHitParticles(nearby.position, const Color(0xFFA47148));
    showToast(_hi
        ? '${nearby.displayName} tod diya (50% saaman wapas mila)'
        : 'Demolished ${nearby.displayName} (50% materials refunded)');
    _emitHudSnapshot();
  }

  void _syncBuildPreview() {
    if (_pendingKitPropType != null) {
      final BlueprintSpec kitSpec = BuildingSystem.getSpec(
        _pendingKitPropType == 'workbench'
            ? BuildableType.workbench
            : BuildableType.campfire,
      );
      final Vector2 aimPoint = _touchBuildTarget ??
          (playerState.position +
              Vector2(cos(playerState.facingAngle),
                      sin(playerState.facingAngle)) *
                  48.0);
      buildPreview.isActive = true;
      buildPreview.selectedSpec = kitSpec;
      buildPreview.currentValidation = _validateAtPoint(
        spec: kitSpec,
        rawPoint: aimPoint,
        checkCost: false,
      );
      return;
    }

    if (!isBuildMode) {
      buildPreview.isActive = false;
      return;
    }

    final BlueprintSpec spec = BuildingSystem.getSpec(selectedBlueprint);
    final Vector2 aimPoint = _touchBuildTarget ??
        (playerState.position +
            Vector2(cos(playerState.facingAngle), sin(playerState.facingAngle)) *
                48.0);
    buildPreview.isActive = true;
    buildPreview.selectedSpec = spec;
    buildPreview.currentValidation = _validateAtPoint(
      spec: spec,
      rawPoint: aimPoint,
      checkCost: true,
    );
  }

  void _enterDungeon(WorldProp entrance) {
    if (_pendingKitPropType != null) {
      cancelPendingKitPlacement();
    }
    isBuildMode = false;
    _touchBuildTarget = null;
    buildPreview.isActive = false;

    _savedOverworldEnemies
      ..clear()
      ..addAll(enemyAi.enemies);
    enemyAi.enemies.clear();
    projectiles.clear();
    lootDrops.clear();

    final DungeonInstance dungeon = DungeonGenerator.generate(
      worldSeed: worldSeed,
      entranceId: entrance.id,
      returnOverworldPos: playerState.position.clone(),
      playerLevel: playerState.level,
    );

    chunkManager.activeDungeon = dungeon;
    enemyAi.enemies.addAll(dungeon.enemies);

    playerState.position.setFrom(dungeon.spawnPosition);
    playerComponent.position.setFrom(dungeon.spawnPosition);

    SoundManager.instance.playSfx(GameSound.bossRoar);
    showToast(_hi
        ? '${dungeon.title} gufa ke andar aa gaye!'
        : 'Descended into ${dungeon.title}!');
    _emitHudSnapshot();
  }

  void _exitDungeon() {
    final DungeonInstance? dungeon = chunkManager.activeDungeon;
    if (dungeon == null) return;

    final Vector2 returnPos = dungeon.returnOverworldPosition.clone();
    dungeon.dispose();
    chunkManager.activeDungeon = null;

    enemyAi.enemies
      ..clear()
      ..addAll(_savedOverworldEnemies);
    _savedOverworldEnemies.clear();
    projectiles.clear();
    lootDrops.clear();

    playerState.position.setFrom(returnPos);
    playerComponent.position.setFrom(returnPos);
    chunkManager.updateAround(playerState.position);

    SoundManager.instance.playSfx(GameSound.pickup);
    showToast(_hi
        ? 'Bahar Overworld mein wapas aa gaye!'
        : 'Returned to the Overworld');
    _emitHudSnapshot();
  }

  void triggerBowShot() {
    if (!playerState.isAlive || _bowCooldown > 0) return;

    final ItemDefinition? bow = inventory.bestAvailableBow;
    if (bow == null) {
      showToast(_hi
          ? 'Pehle ek Bow (Dhanush) banao!'
          : 'Craft or equip a Bow first!');
      return;
    }
    if (inventory.arrowCount <= 0) {
      showToast(_hi
          ? 'Teer khatam! Field Craft se aur banao.'
          : 'Out of Arrows! Craft more in Field Craft.');
      return;
    }

    inventory.removeItem('iron_arrow', 1);
    _bowCooldown = 0.42;

    final Vector2 aimDir =
        Vector2(cos(playerState.facingAngle), sin(playerState.facingAngle));
    projectiles.add(
      ProjectileEntity(
        id: 'parrow_${DateTime.now().microsecondsSinceEpoch}',
        fromPlayer: true,
        position: playerState.position + aimDir * 22.0,
        velocity: aimDir * 520.0,
        damage: bow.attackDamage,
        critChance: bow.id == 'hunter_bow' ? 0.28 : 0.18,
        color: bow.iconColor,
        radius: 5.5,
        isArrow: true,
        lifeRemaining: 1.45,
      ),
    );

    SoundManager.instance.playSfx(GameSound.bowShoot);
    _emitHudSnapshot();
  }

  void recallToOriginSanctuary() {
    if (chunkManager.isInDungeon) return;
    playerState.position.setZero();
    playerComponent.position.setZero();
    chunkManager.updateAround(playerState.position);
    SoundManager.instance.playSfx(GameSound.pickup);
    showToast(_hi
        ? 'Origin Sanctuary wapas pahunch gaye'
        : 'Recalled to Origin Sanctuary');
    _emitHudSnapshot();
  }

  void respawnPlayer() {
    if (chunkManager.isInDungeon) {
      _exitDungeon();
    }
    playerState.respawnAtOrigin();
    playerComponent.position.setFrom(playerState.position);
    projectiles.clear();
    chunkManager.updateAround(playerState.position);
    showToast(_hi
        ? 'Origin Sanctuary par wapas aa gaye'
        : 'Respawned at Origin Sanctuary');
    _emitHudSnapshot();
  }

  void _handleMeleeStrike() {
    SoundManager.instance.playSfx(GameSound.swordSwing);

    final Vector2 forward =
        Vector2(cos(playerState.facingAngle), sin(playerState.facingAngle));
    const double meleeReach = 74.0;
    bool hitAnyEnemy = false;

    for (final EnemyEntity enemy in enemyAi.enemies) {
      if (!enemy.isAlive) continue;
      final Vector2 toEnemy = enemy.position - playerState.position;
      final double dist = toEnemy.length;
      if (dist > meleeReach + enemy.radius || dist < 0.001) continue;

      final double dot = forward.dot(toEnemy / dist);
      if (dot >= 0.22) {
        hitAnyEnemy = true;
        final bool isCrit = _rng.nextDouble() <
            (playerState.dodgeCooldownTimer > 0.5 ? 0.35 : 0.18);
        _damageEnemy(
          enemy: enemy,
          rawDamage: inventory.attackDamage,
          isCritical: isCrit,
          knockbackDir: toEnemy / dist,
        );
      }
    }

    if (hitAnyEnemy) {
      playerState.comboCount++;
      playerState.comboResetTimer = 2.4;

      if (playerState.comboCount >= 3) {
        playerState.comboCount = 0;
        playerState.shockwaveTimer = 0.35;
        playerState.shockwaveOrigin.setFrom(playerState.position);
        SoundManager.instance.playSfx(GameSound.critHit);

        damagePopups.add(
          DamagePopup(
            text: 'AETHER NOVA!',
            origin: playerState.position + Vector2(0, -34),
            color: const Color(0xFF4CC9F0),
            isCritical: true,
          ),
        );

        for (final EnemyEntity enemy in enemyAi.enemies) {
          if (!enemy.isAlive) continue;
          final Vector2 diff = enemy.position - playerState.position;
          final double d = diff.length;
          if (d <= 115.0 + enemy.radius && d > 0.001) {
            _damageEnemy(
              enemy: enemy,
              rawDamage: inventory.attackDamage * 0.65,
              isCritical: true,
              knockbackDir: diff / d,
            );
          }
        }
      }

      final String? broken = inventory.wearMainHandDurability(1);
      if (broken != null) {
        showToast(_hi ? 'Aapka $broken toot gaya!' : 'Your $broken broke!');
      }
      _emitHudSnapshot();
      return;
    }

    final WorldProp? target = chunkManager.findHarvestTargetInArc(
      origin: playerState.position,
      facingAngle: playerState.facingAngle,
      maxRange: 64.0,
    );

    if (target == null) return;

    double damage = inventory.attackDamage;
    Color particleColor = const Color(0xFFD4C5A9);

    if (target.isWoodNode) {
      damage *= inventory.woodcuttingMultiplier;
      particleColor = const Color(0xFF8B5A2B);
    } else if (target.isRockOrOreNode) {
      damage *= inventory.miningMultiplier;
      particleColor = target.type == WorldPropType.goldVein
          ? const Color(0xFFFFD166)
          : (target.type == WorldPropType.ironVein
              ? const Color(0xFFD9824E)
              : const Color(0xFF90A4AE));
    } else if (target.type == WorldPropType.berryBush) {
      particleColor = const Color(0xFF4CAF50);
    }

    target.health -= damage;
    target.hitFlashTimer = 0.16;
    _spawnHitParticles(target.position, particleColor);
    SoundManager.instance.playSfx(GameSound.arrowHit);

    final String? brokenToolName = inventory.wearMainHandDurability(1);
    if (brokenToolName != null) {
      showToast(_hi
          ? 'Aapka $brokenToolName toot gaya!'
          : 'Your $brokenToolName broke!');
    }

    if (target.health <= 0) {
      target.health = 0;
      target.respawnTimer = 150.0;
      _spawnLootForDestroyedProp(target);
      showToast(_hi
          ? '${target.displayName} kaat liya!'
          : 'Harvested ${target.displayName}');
    }

    _emitHudSnapshot();
  }

  void _damageEnemy({
    required EnemyEntity enemy,
    required double rawDamage,
    required bool isCritical,
    required Vector2 knockbackDir,
  }) {
    final double critMult = isCritical ? 1.75 : 1.0;
    final double armorMitigation = 100.0 / (100.0 + enemy.armor);
    final double finalDamage =
        max(2.0, rawDamage * critMult * armorMitigation);

    enemy.health -= finalDamage;
    enemy.hitFlashTimer = 0.16;
    enemy.aiState = EnemyAiState.chase;
    enemy.lastKnownPlayerPos = playerState.position.clone();

    final double kbForce = enemy.isBoss ? 12.0 : 34.0;
    final Vector2 pushed = enemy.position + knockbackDir * kbForce;
    if (chunkManager.canMoveTo(pushed, enemy.radius)) {
      enemy.position.setFrom(pushed);
    }

    _spawnHitParticles(
      enemy.position,
      isCritical ? const Color(0xFFFFD166) : const Color(0xFFE63946),
    );
    damagePopups.add(
      DamagePopup(
        text: isCritical
            ? '-${finalDamage.round()} CRIT!'
            : '-${finalDamage.round()}',
        origin: enemy.position + Vector2(0, -enemy.radius - 10),
        color: isCritical ? const Color(0xFFFFD166) : Colors.white,
        isCritical: isCritical,
      ),
    );

    SoundManager.instance
        .playSfx(isCritical ? GameSound.critHit : GameSound.enemyHit);

    if (enemy.health <= 0) {
      enemy.health = 0;
      SoundManager.instance.playSfx(GameSound.enemyDeath);
      playerState.gold += enemy.goldReward;

      for (final MapEntry<String, int> loot in enemy.lootTable.entries) {
        _dropItem(enemy.position, loot.key, loot.value);
      }

      final String? qBanner =
          questManager.recordEvent(QuestObjectiveType.defeatEnemies, 1);
      if (enemy.isBoss) {
        questManager.recordEvent(QuestObjectiveType.defeatBosses, 1);
        if (chunkManager.isInDungeon) {
          questManager.recordEvent(QuestObjectiveType.clearDungeons, 1);
        }
      }

      final bool leveledUp = playerState.grantXp(enemy.xpReward);
      damagePopups.add(
        DamagePopup(
          text: '+${enemy.xpReward} XP',
          origin: enemy.position + Vector2(0, -24),
          color: const Color(0xFF4CC9F0),
        ),
      );

      if (leveledUp) {
        SoundManager.instance.playSfx(GameSound.levelUp);
        inventory.syncPlayerMaxStats(playerState);
        damagePopups.add(
          DamagePopup(
            text: 'LEVEL UP! LV.${playerState.level}',
            origin: playerState.position + Vector2(0, -36),
            color: const Color(0xFFF4C96B),
            isCritical: true,
            lifespan: 1.3,
          ),
        );
        showToast(_hi
            ? 'Level Up! Aap Level ${playerState.level} par pahunch gaye!'
            : 'Level Up! Reached Level ${playerState.level} (+Max HP & Stamina)');
      } else {
        showToast(qBanner ??
            (_hi
                ? '${enemy.name} ko haraya! +${enemy.goldReward}G & +${enemy.xpReward} XP'
                : 'Defeated ${enemy.name}! +${enemy.goldReward}G & +${enemy.xpReward} XP'));
      }
    }
  }

  void _damagePlayer(
      double rawDamage, Vector2 knockbackDir, String attackerName) {
    if (!playerState.isAlive || playerState.isInvulnerable) return;

    final double defense = inventory.totalDefense;
    final double mitigated = max(2.0, rawDamage * (100.0 / (100.0 + defense)));
    playerState.health = max(0.0, playerState.health - mitigated);
    playerState.invulnerabilityTimer = 0.55;
    playerState.hitFlashTimer = 0.22;

    final Vector2 pushed = playerState.position + knockbackDir * 26.0;
    if (chunkManager.canMoveTo(pushed, GameConfig.playerRadius)) {
      playerState.position.setFrom(pushed);
      playerComponent.position.setFrom(pushed);
    }

    SoundManager.instance.playSfx(GameSound.playerHurt);
    damagePopups.add(
      DamagePopup(
        text: '-${mitigated.round()}',
        origin: playerState.position + Vector2(0, -24),
        color: const Color(0xFFFF4D6D),
        isCritical: true,
      ),
    );

    if (playerState.health <= 0) {
      showToast(_hi
          ? '$attackerName ne aapko hara diya!'
          : 'Defeated by $attackerName!');
    }
    _emitHudSnapshot();
  }

  void _spawnLootForDestroyedProp(WorldProp prop) {
    switch (prop.type) {
      case WorldPropType.oakTree:
      case WorldPropType.pineTree:
      case WorldPropType.palmTree:
      case WorldPropType.swampTree:
        _dropItem(prop.position, 'wood', 2 + _rng.nextInt(3));
        if (_rng.nextDouble() < 0.45) {
          _dropItem(prop.position, 'fiber', 1);
        }
        break;
      case WorldPropType.cactus:
        _dropItem(prop.position, 'fiber', 2 + _rng.nextInt(2));
        _dropItem(prop.position, 'wild_berries', 1);
        break;
      case WorldPropType.stoneBoulder:
        _dropItem(prop.position, 'stone', 2 + _rng.nextInt(3));
        break;
      case WorldPropType.ironVein:
        _dropItem(prop.position, 'iron_ore', 2 + _rng.nextInt(2));
        _dropItem(prop.position, 'stone', 1);
        break;
      case WorldPropType.goldVein:
        _dropItem(prop.position, 'gold_ore', 1 + _rng.nextInt(2));
        _dropItem(prop.position, 'stone', 1);
        break;
      case WorldPropType.berryBush:
        _dropItem(prop.position, 'wild_berries', 2 + _rng.nextInt(2));
        _dropItem(prop.position, 'fiber', 1);
        break;
      default:
        break;
    }
  }

  void _dropItem(Vector2 origin, String itemId, int quantity) {
    for (int i = 0; i < quantity; i++) {
      lootDrops.add(
        LootDrop(
          id: 'drop_${DateTime.now().microsecondsSinceEpoch}_$i',
          itemId: itemId,
          quantity: 1,
          position: origin.clone(),
          rng: _rng,
        ),
      );
    }
  }

  void _spawnHitParticles(Vector2 at, Color color) {
    world.add(
      ParticleSystemComponent(
        position: at.clone(),
        particle: Particle.generate(
          count: 7,
          lifespan: 0.35,
          generator: (i) {
            final double angle = _rng.nextDouble() * pi * 2;
            return AcceleratedParticle(
              speed: Vector2(cos(angle), sin(angle)) *
                  (55 + _rng.nextDouble() * 55),
              child: CircleParticle(
                radius: 2.8,
                paint: Paint()..color = color,
              ),
            );
          },
        ),
      ),
    );
  }

  void triggerInteract() {
    if (!playerState.isAlive) return;

    if (_pendingKitPropType != null) {
      _confirmPendingKitPlacement();
      return;
    }

    if (isBuildMode) {
      confirmBuildPlacement();
      return;
    }

    final NpcEntity? nearbyNpc = _findNearestNpc(playerState.position, 64.0);
    if (nearbyNpc != null) {
      if (nearbyNpc.id == 'npc_elder_thorne') {
        nearbyNpc.dialogueLines
          ..clear()
          ..addAll([
            AppStrings.tr('npc_elder_line1'),
            AppStrings.tr('npc_elder_line2'),
          ]);
      } else if (nearbyNpc.id == 'npc_merchant_mira') {
        nearbyNpc.dialogueLines
          ..clear()
          ..add(AppStrings.tr('npc_mira_line1'));
      } else if (nearbyNpc.id == 'npc_ranger_kael') {
        nearbyNpc.dialogueLines
          ..clear()
          ..add(AppStrings.tr('npc_kael_line1'));
      }

      SoundManager.instance.playSfx(GameSound.pickup);
      activeNpcNotifier.value = nearbyNpc;
      return;
    }

    final WorldProp? nearby =
        chunkManager.findNearestProp(playerState.position, 68.0);
    if (nearby != null) {
      if (nearby.type == WorldPropType.ancientPillar) {
        final int tx = (nearby.position.x / GameConfig.tileSize).floor();
        final int ty = (nearby.position.y / GameConfig.tileSize).floor();
        final bool isNew = questManager.registerLandmarkDiscovery(
          nearby.id,
          'Runic Monolith ($tx, $ty)',
        );
        if (isNew) {
          playerState.gold += 30;
          playerState.grantXp(45);
          SoundManager.instance.playSfx(GameSound.levelUp);
          showToast(_hi
              ? 'Naya Landmark Khoja! +30G & +45 XP'
              : 'Landmark Discovered! +30G & +45 XP');
        } else {
          showToast(_hi
              ? 'Yeh Runic Monolith pehle hi activate ho chuka hai.'
              : 'Ancient Runic Monolith hums with familiar energy.');
        }
        _emitHudSnapshot();
        return;
      }

      if (nearby.type == WorldPropType.caveEntrance) {
        _enterDungeon(nearby);
        return;
      }

      if (nearby.type == WorldPropType.dungeonExit) {
        _exitDungeon();
        return;
      }

      if (nearby.type == WorldPropType.woodenDoor) {
        nearby.toggleDoor();
        SoundManager.instance.playSfx(GameSound.craft);
        showToast(_hi
            ? (nearby.isDoorOpen ? 'Darwaza Khol Diya' : 'Darwaza Band Kar Diya')
            : (nearby.isDoorOpen ? 'Opened Timber Gate' : 'Closed Timber Gate'));
        _emitHudSnapshot();
        return;
      }

      if (nearby.type == WorldPropType.storageChest) {
        SoundManager.instance.playSfx(GameSound.pickup);
        openChestNotifier.value = nearby;
        return;
      }

      if (nearby.type == WorldPropType.timberHouse) {
        playerState.health = playerState.maxHealth;
        playerState.stamina = playerState.maxStamina;
        environment.timeOfDayHours = 7.0;
        environment.dayCount++;
        SoundManager.instance.playSfx(GameSound.levelUp);
        showToast(_hi
            ? 'Cabin mein aaram kiya — Subah ho gayi (Full HP & Stamina)'
            : 'Rested in Timber Cabin until Dawn (Full HP & Stamina restored)');
        _emitHudSnapshot();
        return;
      }

      if (nearby.type == WorldPropType.treasureChest) {
        final bool alreadyLooted =
            nearby.isOpened || openedChestIds.contains(nearby.id);
        if (!alreadyLooted) {
          nearby.isOpened = true;
          openedChestIds.add(nearby.id);
          final int goldFound = 25 + _rng.nextInt(26);
          playerState.gold += goldFound;
          _dropItem(nearby.position, 'iron_ingot', 1);
          _dropItem(nearby.position, 'healing_salve', 1);
          _dropItem(nearby.position, 'iron_arrow', 6);
          SoundManager.instance.playSfx(GameSound.pickup);
          showToast(_hi
              ? 'Khazana Khula! +${goldFound}G aur Rare Saaman mila!'
              : 'Opened Chest! +${goldFound}G & Rare Supplies');
        } else {
          nearby.isOpened = true;
          showToast(_hi ? 'Yeh sandook khaali hai' : 'Chest is already empty');
        }
        _emitHudSnapshot();
        return;
      }

      if (nearby.type == WorldPropType.berryBush) {
        nearby.health = 0;
        nearby.respawnTimer = 120.0;
        _dropItem(nearby.position, 'wild_berries', 2);
        _dropItem(nearby.position, 'fiber', 1);
        SoundManager.instance.playSfx(GameSound.pickup);
        showToast(_hi ? 'Jungli Berries tod li!' : 'Foraged Wild Berry Bush');
        _emitHudSnapshot();
        return;
      }

      if (nearby.type == WorldPropType.campfire) {
        playerState.health =
            (playerState.health + 8).clamp(0.0, playerState.maxHealth);
        showToast(_hi
            ? 'Campfire se garmi mili (+8 HP) — Khana pakane ke liye BANAO kholein!'
            : 'Warmed by Campfire (+8 HP) — Open Craft menu to cook!');
        _emitHudSnapshot();
        return;
      }

      if (nearby.type == WorldPropType.workbench ||
          nearby.type == WorldPropType.furnace) {
        showToast(_hi
            ? '${nearby.displayName} taiyar hai — BANAO (C) menu kholein!'
            : '${nearby.displayName} ready — Open Craft menu!');
        _emitHudSnapshot();
        return;
      }

      if (nearby.isHarvestable) {
        showToast(_hi
            ? '${nearby.displayName} kaatne ke liye MAARO (J) dabayein'
            : 'Tap STRIKE (J) to harvest ${nearby.displayName}');
        return;
      }
    }

    if (chunkManager.isNearWater(playerState.position)) {
      if (inventory.hasFishingRodEquipped) {
        if (playerState.stamina < 10) {
          showToast(_hi
              ? 'Machhli pakadne ke liye Stamina kam hai'
              : 'Too exhausted to cast fishing rod');
          return;
        }
        playerState.stamina -= 10;
        inventory.wearMainHandDurability(1);
        if (_rng.nextDouble() < 0.78) {
          _dropItem(playerState.position, 'raw_fish', 1);
          SoundManager.instance.playSfx(GameSound.pickup);
          showToast(
              _hi ? 'Taaza Machhli pakad li!' : 'Caught a Fresh River Fish!');
        } else {
          showToast(_hi
              ? 'Machhli phisal gayi — phir se try karein!'
              : 'The fish slipped away—cast again!');
        }
        _emitHudSnapshot();
        return;
      }

      if (inventory.countOf('waterskin_empty') > 0) {
        inventory.replaceFirstItem('waterskin_empty', 'waterskin_full');
        playerState.thirst =
            (playerState.thirst + 30).clamp(0.0, playerState.maxThirst);
        SoundManager.instance.playSfx(GameSound.pickup);
        showToast(_hi
            ? 'Waterskin paani se bhar li aur paani piya!'
            : 'Refilled Leather Waterskin & Drank Water!');
        _emitHudSnapshot();
        return;
      }

      playerState.thirst =
          (playerState.thirst + 32).clamp(0.0, playerState.maxThirst);
      SoundManager.instance.playSfx(GameSound.pickup);
      showToast(_hi
          ? 'Taaza paani piya (+32 Thirst)'
          : 'Drank Fresh Water (+32 Thirst)');
      _emitHudSnapshot();
      return;
    }

    showToast(
        _hi ? 'Paas mein kuch nahi hai' : 'Nothing nearby to interact with');
  }

  void quickConsumeFirstEdible() {
    if (!playerState.isAlive) return;
    final int? slot = inventory.findFirstConsumableSlot();
    if (slot == null) {
      showToast(_hi
          ? 'Bag mein koi khana ya paani nahi hai'
          : 'No food or water in backpack');
      return;
    }
    final InventoryActionResult res = inventory.activateSlot(slot, playerState);
    if (res.success) {
      SoundManager.instance.playSfx(GameSound.pickup);
    }
    showToast(res.message);
    _emitHudSnapshot();
  }

  void placePropFromInventorySlot(int slotIndex) {
    final String? rawItemId =
        (slotIndex >= 0 && slotIndex < inventory.slots.length)
            ? inventory.slots[slotIndex]?.itemId
            : null;
    final InventoryActionResult res =
        inventory.activateSlot(slotIndex, playerState);
    if (res.placeablePropType != null) {
      isBuildMode = false;
      _pendingKitPropType = res.placeablePropType;
      _pendingKitItemId = rawItemId;
      _pendingKitHotbarIndex = null;
      _pendingKitName =
          rawItemId != null ? ItemCatalog.get(rawItemId).name : 'Structure';
      _touchBuildTarget = playerState.position +
          Vector2(cos(playerState.facingAngle), sin(playerState.facingAngle)) *
              48.0;
      _syncBuildPreview();
      showToast(_hi
          ? 'Zameen par kahin bhi tap karke $_pendingKitName lagayein!'
          : 'Tap anywhere on the ground to place $_pendingKitName!');
    } else {
      showToast(res.message);
    }
    _emitHudSnapshot();
  }

  void showToast(String message) {
    toastNotifier.value = message;
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (dt > 0.0005 && dt < 0.5) {
      final double instantFps = (1.0 / dt).clamp(1.0, 240.0);
      _smoothedFps = _smoothedFps * 0.90 + instantFps * 0.10;
    }

    if (_bowCooldown > 0) {
      _bowCooldown = max(0.0, _bowCooldown - dt);
    }

    if (joystick.relativeDelta.length2 > 0.01) {
      playerComponent.moveInput = joystick.relativeDelta.clone();
    } else {
      playerComponent.moveInput = _keyboardDirection.clone();
    }

    chunkManager.update(dt, playerState.position);
    _updateAetherRifts(dt);
    if (isBuildMode || _pendingKitPropType != null) {
      _syncBuildPreview();
    }

    enemyAi.update(
      dt: dt,
      player: playerState,
      chunkManager: chunkManager,
      environment: environment,
      onPlayerHit: _damagePlayer,
      onSpawnProjectile: (proj) => projectiles.add(proj),
      onBossEncountered: (bossName) {
        SoundManager.instance.playSfx(GameSound.bossRoar);
        showToast(_hi
            ? 'KHATRA! Paas mein Boss hai: $bossName!'
            : 'BOSS NEARBY: $bossName!');
      },
    );
    _updateProjectiles(dt);
    _updateLootDrops(dt);
    _updateDamagePopups(dt);

    final BiomeType currentBiome =
        chunkManager.getBiomeAtWorldPos(playerState.position);
    environment.update(dt, currentBiome);

    _hudSyncTimer += dt;
    if (_hudSyncTimer >= 0.08) {
      _hudSyncTimer = 0.0;
      _emitHudSnapshot();
    }
  }

  void _updateProjectiles(double dt) {
    for (int i = projectiles.length - 1; i >= 0; i--) {
      final ProjectileEntity proj = projectiles[i];
      proj.lifeRemaining -= dt;
      proj.position.addScaled(proj.velocity, dt);

      if (proj.lifeRemaining <= 0) {
        projectiles.removeAt(i);
        continue;
      }

      final WorldProp? hitProp = chunkManager.findNearestProp(proj.position, 16.0);
      if (hitProp != null && hitProp.isSolid && !hitProp.isDestroyed) {
        _spawnHitParticles(proj.position, const Color(0xFFD4A373));
        SoundManager.instance.playSfx(GameSound.arrowHit);
        projectiles.removeAt(i);
        continue;
      }

      if (proj.fromPlayer) {
        bool hitEnemy = false;
        for (final EnemyEntity enemy in enemyAi.enemies) {
          if (!enemy.isAlive) continue;
          if (proj.position.distanceTo(enemy.position) <=
              enemy.radius + proj.radius) {
            final bool isCrit = _rng.nextDouble() < proj.critChance;
            _damageEnemy(
              enemy: enemy,
              rawDamage: proj.damage,
              isCritical: isCrit,
              knockbackDir: proj.velocity.normalized(),
            );
            hitEnemy = true;
            break;
          }
        }
        if (hitEnemy) {
          projectiles.removeAt(i);
        }
      } else {
        if (playerState.isAlive &&
            proj.position.distanceTo(playerState.position) <=
                GameConfig.playerRadius + proj.radius) {
          _damagePlayer(proj.damage, proj.velocity.normalized(), 'Ranged Foe');
          projectiles.removeAt(i);
        }
      }
    }
  }

  void _updateLootDrops(double dt) {
    for (int i = lootDrops.length - 1; i >= 0; i--) {
      final LootDrop drop = lootDrops[i];
      drop.update(dt);

      if (drop.age > 0.32 && playerState.isAlive) {
        final Vector2 toPlayer = playerState.position - drop.position;
        final double dist = toPlayer.length;
        if (dist < 68.0 && dist > 0.001) {
          drop.position.addScaled(toPlayer / dist, 230.0 * dt);
        }
        if (dist < 22.0) {
          final int leftover =
              inventory.addItem(drop.itemId, quantity: drop.quantity);
          if (leftover == 0) {
            final ItemDefinition def = ItemCatalog.get(drop.itemId);
            SoundManager.instance.playSfx(GameSound.pickup);

            String? qBanner;
            if (drop.itemId == 'wood') {
              qBanner = questManager.recordEvent(
                  QuestObjectiveType.gatherWood, drop.quantity);
            } else if (drop.itemId == 'stone' ||
                drop.itemId == 'iron_ore' ||
                drop.itemId == 'gold_ore') {
              qBanner = questManager.recordEvent(
                  QuestObjectiveType.mineStoneOrOre, drop.quantity);
            }

            showToast(qBanner ?? '+${drop.quantity} ${def.name}');
            lootDrops.removeAt(i);
          }
        }
      }
    }
  }

  void _updateDamagePopups(double dt) {
    for (int i = damagePopups.length - 1; i >= 0; i--) {
      damagePopups[i].update(dt);
      if (damagePopups[i].isExpired) {
        damagePopups.removeAt(i);
      }
    }
  }

  ({String label, double? angle, int distMeters}) _computeObjectiveBeacon() {
    if (questManager.claimableCount > 0) {
      return (
        label: _hi
            ? 'Mission Poora! MISSION par tap karke inaam lein'
            : 'Quest Ready! Tap Quests to Claim Reward',
        angle: null,
        distMeters: 0,
      );
    }

    if (chunkManager.isInDungeon && chunkManager.activeDungeon != null) {
      final dungeon = chunkManager.activeDungeon!;
      EnemyEntity? boss;
      for (final e in enemyAi.enemies) {
        if (e.isAlive && e.isBoss) {
          boss = e;
          break;
        }
      }
      if (boss != null) {
        final Vector2 diff = boss.position - playerState.position;
        return (
          label: _hi ? 'Boss: ${boss.name}' : 'Slay ${boss.name}',
          angle: atan2(diff.y, diff.x),
          distMeters: (diff.length / GameConfig.tileSize).round(),
        );
      }
      final Vector2 toExit = dungeon.exitPosition - playerState.position;
      return (
        label: _hi ? 'Seedi Se Bahar Niklein' : 'Climb Exit Ladder',
        angle: atan2(toExit.y, toExit.x),
        distMeters: (toExit.length / GameConfig.tileSize).round(),
      );
    }

    final QuestProgress? mainQ = questManager.activeMainQuest;
    if (mainQ != null) {
      switch (mainQ.definition.objectiveType) {
        case QuestObjectiveType.gatherWood:
          final WorldProp? tree = _findNearestPropMatching((p) => p.isWoodNode);
          if (tree != null) {
            final Vector2 diff = tree.position - playerState.position;
            return (
              label: _hi
                  ? 'Ped Kaatein (Wood)'
                  : 'Chop Trees (${mainQ.currentCount}/${mainQ.definition.targetCount})',
              angle: atan2(diff.y, diff.x),
              distMeters: (diff.length / GameConfig.tileSize).round(),
            );
          }
          break;
        case QuestObjectiveType.craftItems:
          return (
            label: _hi
                ? 'BANAO (C) kholkar ${mainQ.definition.targetCount - mainQ.currentCount} items banayein'
                : 'Open Craft (C) to Craft ${mainQ.definition.targetCount - mainQ.currentCount} Items',
            angle: null,
            distMeters: 0,
          );
        case QuestObjectiveType.clearDungeons:
          final WorldProp? cave = _findNearestPropMatching(
              (p) => p.type == WorldPropType.caveEntrance);
          if (cave != null) {
            final Vector2 diff = cave.position - playerState.position;
            return (
              label: 'Subterranean Cavern',
              angle: atan2(diff.y, diff.x),
              distMeters: (diff.length / GameConfig.tileSize).round(),
            );
          }
          break;
        default:
          break;
      }
    }

    for (final AetherRift rift in aetherRifts) {
      if (!rift.isCleared) {
        final Vector2 diff = rift.position - playerState.position;
        return (
          label: rift.name,
          angle: atan2(diff.y, diff.x),
          distMeters: (diff.length / GameConfig.tileSize).round(),
        );
      }
    }

    final Vector2 toMira = npcs[1].position - playerState.position;
    return (
      label: 'Caravan Master Mira',
      angle: atan2(toMira.y, toMira.x),
      distMeters: (toMira.length / GameConfig.tileSize).round(),
    );
  }

  WorldProp? _findNearestPropMatching(bool Function(WorldProp p) predicate) {
    WorldProp? best;
    double bestSq = double.infinity;
    for (final chunk in chunkManager.activeChunks) {
      for (final prop in chunk.props) {
        if (prop.isDestroyed || !predicate(prop)) continue;
        final double dSq = playerState.position.distanceToSquared(prop.position);
        if (dSq < bestSq) {
          bestSq = dSq;
          best = prop;
        }
      }
    }
    return best;
  }

  String? _resolveContextActionLabel(WorldProp? nearby, NpcEntity? nearbyNpc) {
    if (_pendingKitPropType != null) {
      return _hi
          ? '${_pendingKitName ?? 'Kit'} Lagayein'
          : 'Place ${_pendingKitName ?? 'Item'}';
    }
    if (isBuildMode) {
      final String name = BuildingSystem.getSpec(selectedBlueprint).name;
      return _hi ? '$name Lagayein' : 'Place $name';
    }
    if (nearbyNpc != null) {
      if (nearbyNpc.role == NpcRole.wanderingMerchant) {
        return _hi
            ? '${nearbyNpc.name} se Khareedein'
            : 'Trade with ${nearbyNpc.name}';
      }
      return _hi
          ? '${nearbyNpc.name} se Baat Karein'
          : 'Talk to ${nearbyNpc.name}';
    }
    if (nearby != null) {
      if (nearby.type == WorldPropType.ancientPillar) {
        return _hi ? 'Runic Monolith Activate Karein' : 'Activate Runic Monolith';
      }
      if (nearby.type == WorldPropType.caveEntrance) {
        return _hi ? 'Gufa Ke Andar Jayein' : 'Enter Subterranean Cavern';
      }
      if (nearby.type == WorldPropType.dungeonExit) {
        return _hi ? 'Seedi Se Bahar Niklein' : 'Climb Ladder to Surface';
      }
      if (nearby.type == WorldPropType.woodenDoor) {
        return _hi
            ? (nearby.isDoorOpen ? 'Darwaza Band Karein' : 'Darwaza Kholein')
            : (nearby.isDoorOpen ? 'Close Timber Gate' : 'Open Timber Gate');
      }
      if (nearby.type == WorldPropType.storageChest) {
        return _hi ? 'Storage Tijori Kholein' : 'Open Storage Chest';
      }
      if (nearby.type == WorldPropType.timberHouse) {
        return _hi ? 'Subah Tak Aaram Karein' : 'Rest Until Dawn';
      }
      if (nearby.type == WorldPropType.treasureChest &&
          !nearby.isOpened &&
          !openedChestIds.contains(nearby.id)) {
        return _hi ? 'Khazana Kholein' : 'Open Ancient Chest';
      }
      if (nearby.type == WorldPropType.berryBush) {
        return _hi ? 'Berries Todein' : 'Forage Wild Berries';
      }
      if (nearby.type == WorldPropType.campfire) {
        return _hi ? 'Campfire Par Aaram Karein' : 'Rest & Cook at Campfire';
      }
      if (nearby.type == WorldPropType.workbench ||
          nearby.type == WorldPropType.furnace) {
        return _hi
            ? '${nearby.displayName} Use Karein'
            : 'Use ${nearby.displayName}';
      }
    }
    if (chunkManager.isNearWater(playerState.position)) {
      if (inventory.hasFishingRodEquipped) {
        return _hi ? 'Machhli Pakdein (Fish)' : 'Cast Fishing Rod';
      }
      if (inventory.countOf('waterskin_empty') > 0) {
        return _hi ? 'Waterskin Paani Se Bharein' : 'Refill Waterskin';
      }
      return _hi ? 'Taaza Paani Piyein' : 'Drink Fresh Water';
    }
    return null;
  }

  List<HotbarSlotSnapshot> _buildHotbarSnapshots() {
    return List.generate(hotbarCount, (i) {
      final InventoryItem? slotItem =
          i < inventory.slots.length ? inventory.slots[i] : null;
      if (slotItem == null) {
        return HotbarSlotSnapshot(
          index: i,
          itemId: null,
          itemName: null,
          quantity: 0,
          isSelected: selectedHotbarIndex == i,
          isWeaponOrTool: false,
          isPlaceable: false,
        );
      }
      final ItemDefinition def = ItemCatalog.get(slotItem.itemId);
      return HotbarSlotSnapshot(
        index: i,
        itemId: slotItem.itemId,
        itemName: def.name,
        quantity: slotItem.quantity,
        isSelected: selectedHotbarIndex == i,
        isWeaponOrTool: _isItemWeaponOrTool(def),
        isPlaceable: _isItemPlaceable(def),
      );
    });
  }

  void _emitHudSnapshot() {
    final BiomeType biome =
        chunkManager.getBiomeAtWorldPos(playerState.position);
    final WorldProp? nearby =
        chunkManager.findNearestProp(playerState.position, 68.0);
    final NpcEntity? nearbyNpc = _findNearestNpc(playerState.position, 64.0);

    final InventoryItem? mainHand = inventory.equipped[EquipSlotType.mainHand];
    final ItemDefinition? mainDef = inventory.equippedMainHandDef;
    double? durRatio;
    if (mainHand != null &&
        mainHand.durability != null &&
        mainDef != null &&
        mainDef.maxDurability > 0) {
      durRatio = (mainHand.durability! / mainDef.maxDurability).clamp(0.0, 1.0);
    }

    final int? quickSlot = inventory.findFirstConsumableSlot();
    final InventoryItem? quickItem =
        quickSlot != null ? inventory.slots[quickSlot] : null;
    final ItemDefinition? quickDef =
        quickItem != null ? ItemCatalog.get(quickItem.itemId) : null;

    final String locationLabel = chunkManager.isInDungeon
        ? chunkManager.activeDungeon!.title
        : biome.displayName;

    final QuestProgress? mainQ = questManager.activeMainQuest;
    final beacon = _computeObjectiveBeacon();

    hudNotifier.value = HudSnapshot(
      fps: _smoothedFps.round(),
      health: playerState.health,
      maxHealth: playerState.maxHealth,
      stamina: playerState.stamina,
      maxStamina: playerState.maxStamina,
      hunger: playerState.hunger,
      maxHunger: playerState.maxHunger,
      thirst: playerState.thirst,
      maxThirst: playerState.maxThirst,
      level: playerState.level,
      xp: playerState.xp,
      xpToNextLevel: playerState.xpToNextLevel,
      gold: playerState.gold,
      dayCount: environment.dayCount,
      clockText: environment.formattedClock,
      weatherLabel: environment.currentWeather.label,
      biomeName: locationLabel,
      playerPos: playerState.position.clone(),
      facingAngle: playerState.facingAngle,
      activeChunks: chunkManager.loadedChunkCount,
      contextActionLabel: _resolveContextActionLabel(nearby, nearbyNpc),
      equippedToolName: mainDef?.name ?? (_hi ? 'Khaali Haath' : 'Unarmed'),
      equippedDurabilityRatio: durRatio,
      quickConsumableName: quickDef?.name,
      quickConsumableCount: quickItem?.quantity ?? 0,
      arrowCount: inventory.arrowCount,
      hasBow: inventory.bestAvailableBow != null,
      availableStations: chunkManager.getAvailableStations(playerState.position),
      isPlayerDead: !playerState.isAlive,
      isBuildMode: isBuildMode,
      pendingKitName: _pendingKitName,
      selectedBlueprint: selectedBlueprint,
      canBuildCurrent: buildPreview.currentValidation?.isValid ?? false,
      buildBlockedReason: buildPreview.currentValidation?.blockedReason,
      canDemolishNearby: isBuildMode && nearby != null && nearby.isPlayerBuilt,
      isInDungeon: chunkManager.isInDungeon,
      activeQuestTitle: mainQ?.definition.localizedTitle,
      activeQuestProgress: mainQ != null
          ? '${mainQ.currentCount}/${mainQ.definition.targetCount}'
          : null,
      claimableQuestsCount: questManager.claimableCount,
      objectiveLabel: beacon.label,
      objectiveAngle: beacon.angle,
      objectiveDistanceMeters: beacon.distMeters,
      hotbarSlots: _buildHotbarSnapshots(),
      selectedHotbarIndex: selectedHotbarIndex,
    );
  }

  List<List<Color>> sampleMiniMapColors(int gridRadius) {
    final int centerTileX =
        (playerState.position.x / GameConfig.tileSize).floor();
    final int centerTileY =
        (playerState.position.y / GameConfig.tileSize).floor();
    final int diameter = gridRadius * 2 + 1;

    if (chunkManager.isInDungeon) {
      final DungeonInstance dungeon = chunkManager.activeDungeon!;
      return List.generate(diameter, (dy) {
        final int wy = centerTileY - gridRadius + dy;
        return List.generate(diameter, (dx) {
          final int wx = centerTileX - gridRadius + dx;
          return dungeon.isTileWalkable(wx, wy)
              ? const Color(0xFF334155)
              : const Color(0xFF0F172A);
        });
      });
    }

    return List.generate(diameter, (dy) {
      final int wy = centerTileY - gridRadius + dy;
      return List.generate(diameter, (dx) {
        final int wx = centerTileX - gridRadius + dx;
        return chunkManager.generator.sampleBiomeAtTile(wx, wy).baseColor;
      });
    });
  }

  @override
  void onRemove() {
    SoundManager.instance.stopAll();
    chunkManager.disposeAll();
    hudNotifier.dispose();
    toastNotifier.dispose();
    openChestNotifier.dispose();
    activeNpcNotifier.dispose();
    super.onRemove();
  }
}