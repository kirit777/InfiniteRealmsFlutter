import '../core/config/item_catalog.dart';
import '../models/item_model.dart';
import 'inventory_manager.dart';

enum CraftingStation {
  hand,
  campfire,
  workbench,
  furnace,
}

extension CraftingStationExtension on CraftingStation {
  String get label {
    switch (this) {
      case CraftingStation.hand:
        return 'Field Craft';
      case CraftingStation.campfire:
        return 'Campfire';
      case CraftingStation.workbench:
        return 'Workbench';
      case CraftingStation.furnace:
        return 'Furnace';
    }
  }
}

class CraftingRecipe {
  final String id;
  final String outputItemId;
  final int outputQuantity;
  final CraftingStation station;
  final Map<String, int> ingredients;

  const CraftingRecipe({
    required this.id,
    required this.outputItemId,
    this.outputQuantity = 1,
    required this.station,
    required this.ingredients,
  });

  ItemDefinition get outputDef => ItemCatalog.get(outputItemId);
}

class CraftingSystem {
  CraftingSystem._();

  static const List<CraftingRecipe> allRecipes = [
    // --- FIELD / HAND CRAFTING ---
    CraftingRecipe(
      id: 'craft_campfire_kit',
      outputItemId: 'campfire_kit',
      station: CraftingStation.hand,
      ingredients: {'wood': 3, 'stone': 2},
    ),
    CraftingRecipe(
      id: 'forge_ember_relic',
      outputItemId: 'ember_relic',
      station: CraftingStation.workbench,
      ingredients: {'aether_shard': 2, 'gold_ingot': 1},
    ),
    CraftingRecipe(
      id: 'forge_tide_relic',
      outputItemId: 'tide_relic',
      station: CraftingStation.workbench,
      ingredients: {'aether_shard': 2, 'iron_ingot': 2},
    ),
    CraftingRecipe(
      id: 'craft_workbench_kit',
      outputItemId: 'workbench_kit',
      station: CraftingStation.hand,
      ingredients: {'wood': 6, 'stone': 3},
    ),
    CraftingRecipe(
      id: 'craft_wooden_bow',
      outputItemId: 'wooden_bow',
      station: CraftingStation.hand,
      ingredients: {'wood': 4, 'fiber': 2},
    ),
    CraftingRecipe(
      id: 'craft_iron_arrows',
      outputItemId: 'iron_arrow',
      outputQuantity: 8,
      station: CraftingStation.hand,
      ingredients: {'wood': 2, 'stone': 1, 'fiber': 1},
    ),
    CraftingRecipe(
      id: 'craft_stone_axe',
      outputItemId: 'stone_axe',
      station: CraftingStation.hand,
      ingredients: {'wood': 3, 'stone': 2, 'fiber': 1},
    ),
    CraftingRecipe(
      id: 'craft_stone_pickaxe',
      outputItemId: 'stone_pickaxe',
      station: CraftingStation.hand,
      ingredients: {'wood': 3, 'stone': 3, 'fiber': 1},
    ),
    CraftingRecipe(
      id: 'craft_healing_salve',
      outputItemId: 'healing_salve',
      station: CraftingStation.hand,
      ingredients: {'wild_berries': 3, 'fiber': 2},
    ),

    // --- CAMPFIRE COOKING & BASIC SMELTING ---
    CraftingRecipe(
      id: 'cook_grilled_fish',
      outputItemId: 'cooked_fish',
      station: CraftingStation.campfire,
      ingredients: {'raw_fish': 1, 'wood': 1},
    ),
    CraftingRecipe(
      id: 'cook_roasted_berries',
      outputItemId: 'roasted_berries',
      station: CraftingStation.campfire,
      ingredients: {'wild_berries': 2},
    ),
    CraftingRecipe(
      id: 'smelt_iron_ingot',
      outputItemId: 'iron_ingot',
      station: CraftingStation.campfire,
      ingredients: {'iron_ore': 2, 'wood': 1},
    ),
    CraftingRecipe(
      id: 'smelt_gold_ingot',
      outputItemId: 'gold_ingot',
      station: CraftingStation.campfire,
      ingredients: {'gold_ore': 2, 'wood': 1},
    ),

    // --- FURNACE HIGH-YIELD SMELTING ---
    CraftingRecipe(
      id: 'furnace_iron_batch',
      outputItemId: 'iron_ingot',
      outputQuantity: 2,
      station: CraftingStation.furnace,
      ingredients: {'iron_ore': 3, 'wood': 1},
    ),
    CraftingRecipe(
      id: 'furnace_gold_batch',
      outputItemId: 'gold_ingot',
      outputQuantity: 2,
      station: CraftingStation.furnace,
      ingredients: {'gold_ore': 3, 'wood': 1},
    ),
    CraftingRecipe(
      id: 'furnace_arrow_bundle',
      outputItemId: 'iron_arrow',
      outputQuantity: 16,
      station: CraftingStation.furnace,
      ingredients: {'iron_ingot': 1, 'wood': 2, 'fiber': 1},
    ),

    // --- WORKBENCH FORGING ---
    CraftingRecipe(
      id: 'forge_fishing_rod',
      outputItemId: 'fishing_rod',
      station: CraftingStation.workbench,
      ingredients: {'wood': 4, 'fiber': 3},
    ),
    CraftingRecipe(
      id: 'forge_leather_tunic',
      outputItemId: 'leather_tunic',
      station: CraftingStation.workbench,
      ingredients: {'fiber': 6, 'wood': 2},
    ),
    CraftingRecipe(
      id: 'forge_iron_sword',
      outputItemId: 'iron_sword',
      station: CraftingStation.workbench,
      ingredients: {'iron_ingot': 3, 'wood': 2},
    ),
    CraftingRecipe(
      id: 'forge_hunter_bow',
      outputItemId: 'hunter_bow',
      station: CraftingStation.workbench,
      ingredients: {'iron_ingot': 2, 'wood': 4, 'fiber': 3},
    ),
    CraftingRecipe(
      id: 'forge_iron_axe',
      outputItemId: 'iron_axe',
      station: CraftingStation.workbench,
      ingredients: {'iron_ingot': 3, 'wood': 2, 'fiber': 1},
    ),
    CraftingRecipe(
      id: 'forge_iron_pickaxe',
      outputItemId: 'iron_pickaxe',
      station: CraftingStation.workbench,
      ingredients: {'iron_ingot': 3, 'wood': 2, 'fiber': 1},
    ),
    CraftingRecipe(
      id: 'forge_iron_chestplate',
      outputItemId: 'iron_chestplate',
      station: CraftingStation.workbench,
      ingredients: {'iron_ingot': 5, 'fiber': 3},
    ),
    CraftingRecipe(
      id: 'forge_swiftwind_charm',
      outputItemId: 'swiftwind_charm',
      station: CraftingStation.workbench,
      ingredients: {'gold_ingot': 2, 'fiber': 4},
    ),
  ];

  static bool hasIngredients(CraftingRecipe recipe, InventoryManager inventory) {
    for (final MapEntry<String, int> entry in recipe.ingredients.entries) {
      if (inventory.countOf(entry.key) < entry.value) {
        return false;
      }
    }
    return true;
  }

  static bool canCraft(
    CraftingRecipe recipe,
    InventoryManager inventory,
    Set<CraftingStation> nearbyStations,
  ) {
    if (!nearbyStations.contains(recipe.station)) return false;
    return hasIngredients(recipe, inventory);
  }

  static String? craft(
    CraftingRecipe recipe,
    InventoryManager inventory,
    Set<CraftingStation> nearbyStations,
  ) {
    if (!nearbyStations.contains(recipe.station)) {
      return 'Requires a nearby ${recipe.station.label}';
    }
    if (!hasIngredients(recipe, inventory)) {
      return 'Missing required materials';
    }

    for (final MapEntry<String, int> entry in recipe.ingredients.entries) {
      inventory.removeItem(entry.key, entry.value);
    }

    final int leftover = inventory.addItem(
      recipe.outputItemId,
      quantity: recipe.outputQuantity,
    );
    if (leftover > 0) {
      for (final MapEntry<String, int> entry in recipe.ingredients.entries) {
        inventory.addItem(entry.key, quantity: entry.value);
      }
      return 'Backpack is full!';
    }

    return null;
  }
}