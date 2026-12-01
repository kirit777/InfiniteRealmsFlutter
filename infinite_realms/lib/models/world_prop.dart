import 'package:flame/components.dart';
import 'item_model.dart';

enum WorldPropType {
  oakTree,
  pineTree,
  palmTree,
  swampTree,
  cactus,
  stoneBoulder,
  ironVein,
  goldVein,
  berryBush,
  treasureChest,
  ancientPillar,
  caveEntrance,
  dungeonExit,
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

class WorldProp {
  final String id;
  final WorldPropType type;
  final Vector2 position;
  final double collisionRadius;
  final double visualRadius;
  bool isSolid;
  final int variantSeed;
  double health;
  final double maxHealth;
  bool isOpened;
  bool isDoorOpen;
  final bool isPlayerBuilt;
  List<InventoryItem?>? chestSlots;
  double hitFlashTimer;
  double respawnTimer;
  double trapCooldown;

  WorldProp({
    required this.id,
    required this.type,
    required this.position,
    required this.collisionRadius,
    required this.visualRadius,
    required this.isSolid,
    required this.variantSeed,
    required this.maxHealth,
    this.isOpened = false,
    this.isDoorOpen = false,
    this.isPlayerBuilt = false,
    this.chestSlots,
    this.hitFlashTimer = 0.0,
    this.respawnTimer = 0.0,
    this.trapCooldown = 0.0,
  }) : health = maxHealth;

  bool get isDestroyed => health <= 0;

  bool get isWoodNode =>
      type == WorldPropType.oakTree ||
      type == WorldPropType.pineTree ||
      type == WorldPropType.palmTree ||
      type == WorldPropType.swampTree ||
      type == WorldPropType.cactus;

  bool get isRockOrOreNode =>
      type == WorldPropType.stoneBoulder ||
      type == WorldPropType.ironVein ||
      type == WorldPropType.goldVein;

  bool get isHarvestable =>
      isWoodNode || isRockOrOreNode || type == WorldPropType.berryBush;

  void toggleDoor() {
    if (type != WorldPropType.woodenDoor) return;
    isDoorOpen = !isDoorOpen;
    isSolid = !isDoorOpen;
  }

  String get displayName {
    switch (type) {
      case WorldPropType.oakTree:
        return 'Oak Tree';
      case WorldPropType.pineTree:
        return 'Frost Pine';
      case WorldPropType.palmTree:
        return 'Oasis Palm';
      case WorldPropType.swampTree:
        return 'Willow Snag';
      case WorldPropType.cactus:
        return 'Desert Cactus';
      case WorldPropType.stoneBoulder:
        return 'Granite Boulder';
      case WorldPropType.ironVein:
        return 'Iron Ore Deposit';
      case WorldPropType.goldVein:
        return 'Gold Ore Deposit';
      case WorldPropType.berryBush:
        return 'Wild Berry Bush';
      case WorldPropType.treasureChest:
        return isOpened ? 'Opened Chest' : 'Ancient Chest';
      case WorldPropType.ancientPillar:
        return 'Runic Monolith';
      case WorldPropType.caveEntrance:
        return 'Subterranean Cavern';
      case WorldPropType.dungeonExit:
        return 'Surface Ladder';
      case WorldPropType.campfire:
        return 'Blazing Campfire';
      case WorldPropType.workbench:
        return 'Artisan Workbench';
      case WorldPropType.furnace:
        return 'Stone Smelting Furnace';
      case WorldPropType.storageChest:
        return 'Storage Chest';
      case WorldPropType.woodenWall:
        return 'Timber Wall';
      case WorldPropType.stoneWall:
        return 'Stone Wall';
      case WorldPropType.woodenDoor:
        return isDoorOpen ? 'Open Timber Gate' : 'Closed Timber Gate';
      case WorldPropType.timberHouse:
        return 'Timber Cabin';
      case WorldPropType.spikeTrap:
        return 'Spike Trap';
    }
  }
}