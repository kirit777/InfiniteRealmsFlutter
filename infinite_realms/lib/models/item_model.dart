import 'package:flutter/material.dart';

enum ItemCategory {
  weapon,
  tool,
  armor,
  accessory,
  consumable,
  material,
  placeable,
}

enum EquipSlotType {
  mainHand,
  armor,
  accessory,
}

enum ItemRarity {
  common,
  uncommon,
  rare,
  epic,
}

extension ItemRarityExtension on ItemRarity {
  Color get color {
    switch (this) {
      case ItemRarity.common:
        return const Color(0xFFB0BEC5);
      case ItemRarity.uncommon:
        return const Color(0xFF4CC9F0);
      case ItemRarity.rare:
        return const Color(0xFFF4C96B);
      case ItemRarity.epic:
        return const Color(0xFFC77DFF);
    }
  }

  String get label {
    switch (this) {
      case ItemRarity.common:
        return 'Common';
      case ItemRarity.uncommon:
        return 'Uncommon';
      case ItemRarity.rare:
        return 'Rare';
      case ItemRarity.epic:
        return 'Epic';
    }
  }
}

class ItemDefinition {
  final String id;
  final String name;
  final String description;
  final ItemCategory category;
  final ItemRarity rarity;
  final IconData icon;
  final Color iconColor;
  final bool stackable;
  final int maxStack;
  final int valueGold;

  // Equipment & Tool Stats
  final EquipSlotType? equipSlot;
  final int maxDurability; // 0 = indestructible / non-durable
  final double attackDamage;
  final double woodcuttingPower;
  final double miningPower;
  final double defense;
  final double bonusMaxHealth;
  final double bonusMaxStamina;
  final double speedBonus;

  // Consumable Restoration
  final double healAmount;
  final double hungerRestore;
  final double thirstRestore;
  final String? transformOnConsumeId;

  // Placeable World Prop ID
  final String? placeablePropType;

  const ItemDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.rarity = ItemRarity.common,
    required this.icon,
    required this.iconColor,
    this.stackable = true,
    this.maxStack = 64,
    this.valueGold = 5,
    this.equipSlot,
    this.maxDurability = 0,
    this.attackDamage = 0,
    this.woodcuttingPower = 1.0,
    this.miningPower = 1.0,
    this.defense = 0,
    this.bonusMaxHealth = 0,
    this.bonusMaxStamina = 0,
    this.speedBonus = 0,
    this.healAmount = 0,
    this.hungerRestore = 0,
    this.thirstRestore = 0,
    this.transformOnConsumeId,
    this.placeablePropType,
  });

  bool get isEquippable => equipSlot != null;
  bool get isConsumable => category == ItemCategory.consumable;
  bool get isPlaceable => category == ItemCategory.placeable;
}

class InventoryItem {
  final String itemId;
  int quantity;
  int? durability;

  InventoryItem({
    required this.itemId,
    this.quantity = 1,
    this.durability,
  });

  InventoryItem copyWith({
    String? itemId,
    int? quantity,
    int? durability,
  }) {
    return InventoryItem(
      itemId: itemId ?? this.itemId,
      quantity: quantity ?? this.quantity,
      durability: durability ?? this.durability,
    );
  }
}