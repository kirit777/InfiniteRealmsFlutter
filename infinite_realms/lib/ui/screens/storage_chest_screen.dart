import 'package:flutter/material.dart';
import '../../core/config/item_catalog.dart';
import '../../l10n/app_strings.dart';
import '../../models/item_model.dart';
import '../../models/world_prop.dart';
import '../../systems/inventory_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/item_artwork_widget.dart';

class StorageChestScreen extends StatefulWidget {
  final WorldProp chestProp;
  final InventoryManager inventory;

  const StorageChestScreen({
    super.key,
    required this.chestProp,
    required this.inventory,
  });

  @override
  State<StorageChestScreen> createState() => _StorageChestScreenState();
}

class _StorageChestScreenState extends State<StorageChestScreen> {
  List<InventoryItem?> get _chestSlots {
    widget.chestProp.chestSlots ??= List<InventoryItem?>.filled(16, null);
    return widget.chestProp.chestSlots!;
  }

  void _depositFromBackpack(int backpackIndex) {
    final InventoryItem? item = widget.inventory.slots[backpackIndex];
    if (item == null) return;
    final ItemDefinition def = ItemCatalog.get(item.itemId);

    if (def.stackable) {
      for (int i = 0; i < _chestSlots.length; i++) {
        final InventoryItem? cItem = _chestSlots[i];
        if (cItem != null &&
            cItem.itemId == item.itemId &&
            cItem.quantity < def.maxStack) {
          final int space = def.maxStack - cItem.quantity;
          final int move = item.quantity < space ? item.quantity : space;
          cItem.quantity += move;
          item.quantity -= move;
          if (item.quantity <= 0) {
            widget.inventory.slots[backpackIndex] = null;
          }
          setState(() {});
          return;
        }
      }
    }

    final int emptyIdx = _chestSlots.indexWhere((e) => e == null);
    if (emptyIdx != -1) {
      _chestSlots[emptyIdx] = item;
      widget.inventory.slots[backpackIndex] = null;
      setState(() {});
    }
  }

  void _withdrawToBackpack(int chestIndex) {
    final InventoryItem? item = _chestSlots[chestIndex];
    if (item == null) return;

    final int leftover = widget.inventory.addItem(
      item.itemId,
      quantity: item.quantity,
      durability: item.durability,
    );
    if (leftover == 0) {
      _chestSlots[chestIndex] = null;
    } else {
      item.quantity = leftover;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.panelDark,
        elevation: 0,
        title: Text(
          AppStrings.tr('chest_title'),
          style: const TextStyle(
            color: AppTheme.accentGold,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
          ),
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                AppStrings.tr('tap_transfer_hint'),
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Container(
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
                      AppStrings.tr('backpack_store_header'),
                      style: const TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: GridView.builder(
                        itemCount: InventoryManager.backpackCapacity,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 6,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemBuilder: (context, index) {
                          return _TransferSlotTile(
                            item: widget.inventory.slots[index],
                            onTap: () => _depositFromBackpack(index),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.panelDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.accentGold, width: 1.4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.tr('chest_vault_header'),
                      style: const TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: GridView.builder(
                        itemCount: _chestSlots.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemBuilder: (context, index) {
                          return _TransferSlotTile(
                            item: _chestSlots[index],
                            onTap: () => _withdrawToBackpack(index),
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

class _TransferSlotTile extends StatelessWidget {
  final InventoryItem? item;
  final VoidCallback onTap;

  const _TransferSlotTile({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ItemDefinition? def =
        item != null ? ItemCatalog.get(item!.itemId) : null;
    return InkWell(
      onTap: item != null ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black38,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: def != null
                ? def.rarity.color.withValues(alpha: 0.55)
                : Colors.white12,
          ),
        ),
        child: item == null || def == null
            ? const SizedBox.shrink()
            : Stack(
                children: [
                  Center(
                    child: ItemArtworkWidget(itemId: def.id, size: 28),
                  ),
                  if (item!.quantity > 1)
                    Positioned(
                      right: 4,
                      bottom: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          '${item!.quantity}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}