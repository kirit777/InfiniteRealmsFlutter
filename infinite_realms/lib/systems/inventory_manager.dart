import 'package:flutter/foundation.dart';
import '../core/config/game_config.dart';
import '../core/config/item_catalog.dart';
import '../models/item_model.dart';
import '../models/player_state.dart';

class InventoryActionResult {
  final bool success;
  final String message;
  final String? placeablePropType;

  const InventoryActionResult({
    required this.success,
    required this.message,
    this.placeablePropType,
  });
}

class InventoryManager extends ChangeNotifier {
  static const int backpackCapacity = 24;

  final List<InventoryItem?> slots =
      List<InventoryItem?>.filled(backpackCapacity, null);

  final Map<EquipSlotType, InventoryItem?> equipped = {
    EquipSlotType.mainHand: null,
    EquipSlotType.armor: null,
    EquipSlotType.accessory: null,
  };

  void loadStarterLoadout() {
    for (int i = 0; i < backpackCapacity; i++) {
      slots[i] = null;
    }
    equipped[EquipSlotType.mainHand] = InventoryItem(
      itemId: 'rusty_sword',
      quantity: 1,
      durability: ItemCatalog.get('rusty_sword').maxDurability,
    );
    equipped[EquipSlotType.armor] = null;
    equipped[EquipSlotType.accessory] = null;

    addItem('wooden_bow', quantity: 1);
    addItem('iron_arrow', quantity: 12);
    addItem('waterskin_full', quantity: 1);
    addItem('wild_berries', quantity: 3);
    addItem('wood', quantity: 4);
    addItem('stone', quantity: 2);
  }

  int addItem(String itemId, {int quantity = 1, int? durability}) {
    if (quantity <= 0) return 0;
    final ItemDefinition def = ItemCatalog.get(itemId);
    int remaining = quantity;

    if (def.stackable) {
      for (int i = 0; i < backpackCapacity && remaining > 0; i++) {
        final InventoryItem? existing = slots[i];
        if (existing != null &&
            existing.itemId == itemId &&
            existing.quantity < def.maxStack) {
          final int space = def.maxStack - existing.quantity;
          final int toAdd = remaining < space ? remaining : space;
          existing.quantity += toAdd;
          remaining -= toAdd;
        }
      }
    }

    for (int i = 0; i < backpackCapacity && remaining > 0; i++) {
      if (slots[i] == null) {
        final int toAdd = def.stackable
            ? (remaining < def.maxStack ? remaining : def.maxStack)
            : 1;
        slots[i] = InventoryItem(
          itemId: itemId,
          quantity: toAdd,
          durability:
              def.maxDurability > 0 ? (durability ?? def.maxDurability) : null,
        );
        remaining -= toAdd;
      }
    }

    notifyListeners();
    return remaining;
  }

  int countOf(String itemId) {
    int total = 0;
    for (final InventoryItem? item in slots) {
      if (item != null && item.itemId == itemId) {
        total += item.quantity;
      }
    }
    for (final InventoryItem? eq in equipped.values) {
      if (eq != null && eq.itemId == itemId) {
        total += eq.quantity;
      }
    }
    return total;
  }

  bool removeItem(String itemId, int quantity) {
    if (countOf(itemId) < quantity) return false;
    int remaining = quantity;

    for (int i = backpackCapacity - 1; i >= 0 && remaining > 0; i--) {
      final InventoryItem? item = slots[i];
      if (item != null && item.itemId == itemId) {
        if (item.quantity <= remaining) {
          remaining -= item.quantity;
          slots[i] = null;
        } else {
          item.quantity -= remaining;
          remaining = 0;
        }
      }
    }

    if (remaining > 0) {
      for (final EquipSlotType slotType in equipped.keys) {
        final InventoryItem? eq = equipped[slotType];
        if (eq != null && eq.itemId == itemId && remaining > 0) {
          equipped[slotType] = null;
          remaining -= 1;
        }
      }
    }

    notifyListeners();
    return true;
  }

  bool replaceFirstItem(String targetId, String replacementId) {
    final ItemDefinition repDef = ItemCatalog.get(replacementId);
    for (int i = 0; i < backpackCapacity; i++) {
      final InventoryItem? item = slots[i];
      if (item != null && item.itemId == targetId) {
        slots[i] = InventoryItem(
          itemId: replacementId,
          quantity: 1,
          durability: repDef.maxDurability > 0 ? repDef.maxDurability : null,
        );
        notifyListeners();
        return true;
      }
    }
    return false;
  }

  void moveOrSwapSlots(int fromIndex, int toIndex) {
    if (fromIndex == toIndex ||
        fromIndex < 0 ||
        fromIndex >= backpackCapacity ||
        toIndex < 0 ||
        toIndex >= backpackCapacity) {
      return;
    }

    final InventoryItem? source = slots[fromIndex];
    if (source == null) return;
    final InventoryItem? target = slots[toIndex];

    if (target == null) {
      slots[toIndex] = source;
      slots[fromIndex] = null;
    } else if (source.itemId == target.itemId) {
      final ItemDefinition def = ItemCatalog.get(source.itemId);
      if (def.stackable && target.quantity < def.maxStack) {
        final int space = def.maxStack - target.quantity;
        final int transfer = source.quantity < space ? source.quantity : space;
        target.quantity += transfer;
        source.quantity -= transfer;
        if (source.quantity <= 0) {
          slots[fromIndex] = null;
        }
      } else {
        slots[toIndex] = source;
        slots[fromIndex] = target;
      }
    } else {
      slots[toIndex] = source;
      slots[fromIndex] = target;
    }

    notifyListeners();
  }

  void equipFromSlot(int slotIndex, PlayerState playerState) {
    if (slotIndex < 0 || slotIndex >= backpackCapacity) return;
    final InventoryItem? item = slots[slotIndex];
    if (item == null) return;

    final ItemDefinition def = ItemCatalog.get(item.itemId);
    if (!def.isEquippable || def.equipSlot == null) return;

    final EquipSlotType targetSlot = def.equipSlot!;
    final InventoryItem? previousEquipped = equipped[targetSlot];

    equipped[targetSlot] = item;
    slots[slotIndex] = previousEquipped;
    syncPlayerMaxStats(playerState);
    notifyListeners();
  }

  bool unequipToBackpack(EquipSlotType slotType, PlayerState playerState) {
    final InventoryItem? current = equipped[slotType];
    if (current == null) return false;

    final int emptyIndex = slots.indexWhere((e) => e == null);
    if (emptyIndex == -1) return false;

    slots[emptyIndex] = current;
    equipped[slotType] = null;
    syncPlayerMaxStats(playerState);
    notifyListeners();
    return true;
  }

  InventoryActionResult activateSlot(int slotIndex, PlayerState playerState) {
    if (slotIndex < 0 || slotIndex >= backpackCapacity) {
      return const InventoryActionResult(success: false, message: 'Invalid slot');
    }
    final InventoryItem? item = slots[slotIndex];
    if (item == null) {
      return const InventoryActionResult(success: false, message: 'Empty slot');
    }

    final ItemDefinition def = ItemCatalog.get(item.itemId);

    if (def.isEquippable) {
      equipFromSlot(slotIndex, playerState);
      return InventoryActionResult(
        success: true,
        message: 'Equipped ${def.name}',
      );
    }

    if (def.isConsumable) {
      if (def.healAmount != 0) {
        playerState.health =
            (playerState.health + def.healAmount).clamp(0.0, playerState.maxHealth);
      }
      if (def.hungerRestore != 0) {
        playerState.hunger = (playerState.hunger + def.hungerRestore)
            .clamp(0.0, playerState.maxHunger);
      }
      if (def.thirstRestore != 0) {
        playerState.thirst = (playerState.thirst + def.thirstRestore)
            .clamp(0.0, playerState.maxThirst);
      }

      if (item.quantity > 1) {
        item.quantity -= 1;
        if (def.transformOnConsumeId != null) {
          addItem(def.transformOnConsumeId!, quantity: 1);
        }
      } else {
        if (def.transformOnConsumeId != null) {
          final ItemDefinition nextDef =
              ItemCatalog.get(def.transformOnConsumeId!);
          slots[slotIndex] = InventoryItem(
            itemId: nextDef.id,
            quantity: 1,
            durability:
                nextDef.maxDurability > 0 ? nextDef.maxDurability : null,
          );
        } else {
          slots[slotIndex] = null;
        }
      }

      notifyListeners();
      return InventoryActionResult(
        success: true,
        message: 'Used ${def.name}',
      );
    }

    if (def.isPlaceable && def.placeablePropType != null) {
      final String propType = def.placeablePropType!;
      if (item.quantity > 1) {
        item.quantity -= 1;
      } else {
        slots[slotIndex] = null;
      }
      notifyListeners();
      return InventoryActionResult(
        success: true,
        message: 'Placed ${def.name}',
        placeablePropType: propType,
      );
    }

    return InventoryActionResult(
      success: false,
      message: '${def.name} is a crafting material',
    );
  }

  void dropOneFromSlot(int slotIndex) {
    if (slotIndex < 0 || slotIndex >= backpackCapacity) return;
    final InventoryItem? item = slots[slotIndex];
    if (item == null) return;
    if (item.quantity > 1) {
      item.quantity -= 1;
    } else {
      slots[slotIndex] = null;
    }
    notifyListeners();
  }

  String? wearMainHandDurability([int amount = 1]) {
    final InventoryItem? main = equipped[EquipSlotType.mainHand];
    if (main == null || main.durability == null) return null;

    main.durability = main.durability! - amount;
    if (main.durability! <= 0) {
      final String brokenName = ItemCatalog.get(main.itemId).name;
      equipped[EquipSlotType.mainHand] = null;
      notifyListeners();
      return brokenName;
    }
    notifyListeners();
    return null;
  }

  void syncPlayerMaxStats(PlayerState playerState) {
    double bonusHp = 0;
    double bonusStamina = 0;
    for (final InventoryItem? item in equipped.values) {
      if (item == null) continue;
      final ItemDefinition def = ItemCatalog.get(item.itemId);
      bonusHp += def.bonusMaxHealth;
      bonusStamina += def.bonusMaxStamina;
    }
    playerState.maxHealth = GameConfig.baseMaxHealth + bonusHp;
    playerState.health = playerState.health.clamp(0.0, playerState.maxHealth);

    playerState.maxStamina = GameConfig.baseMaxStamina + bonusStamina;
    playerState.stamina = playerState.stamina.clamp(0.0, playerState.maxStamina);
  }

  ItemDefinition? get equippedMainHandDef {
    final InventoryItem? item = equipped[EquipSlotType.mainHand];
    return item == null ? null : ItemCatalog.get(item.itemId);
  }

  double get relicBonusDamage {
    final InventoryItem? acc = equipped[EquipSlotType.accessory];
    return acc == null ? 0.0 : ItemCatalog.get(acc.itemId).attackDamage;
  }

  double get attackDamage =>
      (equippedMainHandDef?.attackDamage ?? 10.0) + relicBonusDamage;

  double get woodcuttingMultiplier =>
      equippedMainHandDef?.woodcuttingPower ?? 0.9;
  double get miningMultiplier => equippedMainHandDef?.miningPower ?? 0.8;
  bool get hasFishingRodEquipped => equippedMainHandDef?.id == 'fishing_rod';

  /// Best bow available (equipped in Main Hand or carried in backpack)
  ItemDefinition? get bestAvailableBow {
    final ItemDefinition? main = equippedMainHandDef;
    if (main != null && (main.id == 'hunter_bow' || main.id == 'wooden_bow')) {
      return main;
    }
    if (countOf('hunter_bow') > 0) return ItemCatalog.get('hunter_bow');
    if (countOf('wooden_bow') > 0) return ItemCatalog.get('wooden_bow');
    return null;
  }

  int get arrowCount => countOf('iron_arrow');

  double get totalDefense {
    double def = 0;
    for (final InventoryItem? item in equipped.values) {
      if (item != null) def += ItemCatalog.get(item.itemId).defense;
    }
    return def;
  }

  double get speedMultiplier {
    double bonus = 0;
    for (final InventoryItem? item in equipped.values) {
      if (item != null) bonus += ItemCatalog.get(item.itemId).speedBonus;
    }
    return 1.0 + bonus;
  }

  int? findFirstConsumableSlot() {
    for (int i = 0; i < backpackCapacity; i++) {
      final InventoryItem? item = slots[i];
      if (item != null && ItemCatalog.get(item.itemId).isConsumable) {
        return i;
      }
    }
    return null;
  }
}