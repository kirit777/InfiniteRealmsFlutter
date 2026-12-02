import 'package:flutter/material.dart';
import '../../core/config/item_catalog.dart';
import '../../l10n/app_strings.dart';
import '../../models/item_model.dart';
import '../../models/player_state.dart';
import '../../systems/inventory_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/item_artwork_widget.dart';

class InventoryScreen extends StatefulWidget {
  final InventoryManager inventory;
  final PlayerState playerState;
  final void Function(int slotIndex) onPlaceProp;
  final void Function(String message) onFeedback;

  const InventoryScreen({
    super.key,
    required this.inventory,
    required this.playerState,
    required this.onPlaceProp,
    required this.onFeedback,
  });

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  int? _selectedSlot;
  int? _pendingSwapSlot;

  void _onSlotTap(int index) {
    if (_pendingSwapSlot != null) {
      if (_pendingSwapSlot != index) {
        final InventoryItem? temp = widget.inventory.slots[_pendingSwapSlot!];
        widget.inventory.slots[_pendingSwapSlot!] =
            widget.inventory.slots[index];
        widget.inventory.slots[index] = temp;
      }
      setState(() {
        _pendingSwapSlot = null;
        _selectedSlot = index;
      });
      return;
    }

    setState(() {
      _selectedSlot = index;
    });
  }

  void _assignSelectedToHotbar(int hotbarSlot) {
    final int? src = _selectedSlot;
    if (src == null || src < 0 || src >= widget.inventory.slots.length) return;
    if (src != hotbarSlot) {
      final InventoryItem? temp = widget.inventory.slots[hotbarSlot];
      widget.inventory.slots[hotbarSlot] = widget.inventory.slots[src];
      widget.inventory.slots[src] = temp;
    }
    setState(() {
      _selectedSlot = hotbarSlot;
      _pendingSwapSlot = null;
    });
    widget.onFeedback('Assigned to Hotbar Slot ${hotbarSlot + 1}');
  }

  void _activateSelectedSlot() {
    final int? idx = _selectedSlot;
    if (idx == null) return;
    final InventoryItem? item = widget.inventory.slots[idx];
    if (item == null) return;

    final ItemDefinition def = ItemCatalog.get(item.itemId);
    if (def.placeablePropType != null) {
      Navigator.of(context).pop();
      widget.onPlaceProp(idx);
      return;
    }

    final InventoryActionResult res =
        widget.inventory.activateSlot(idx, widget.playerState);
    widget.onFeedback(res.message);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final InventoryItem? selectedItem = (_selectedSlot != null &&
            _selectedSlot! >= 0 &&
            _selectedSlot! < widget.inventory.slots.length)
        ? widget.inventory.slots[_selectedSlot!]
        : null;
    final ItemDefinition? selectedDef =
        selectedItem != null ? ItemCatalog.get(selectedItem.itemId) : null;

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.panelDark,
        elevation: 0,
        title: Text(
          '${AppStrings.tr('bag')}  •  ${widget.playerState.gold}G',
          style: const TextStyle(
            color: AppTheme.accentGold,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                'ATK ${widget.inventory.attackDamage.round()} • DEF ${widget.inventory.totalDefense.round()}',
                style: const TextStyle(
                  color: AppTheme.thirstBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            // Hotbar Hint Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppTheme.panelDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderGold),
              ),
              child: Text(
                _pendingSwapSlot != null
                    ? 'Tap any destination slot to move/swap Slot ${_pendingSwapSlot! + 1}'
                    : 'Slots 1–6 appear in your bottom Hotbar for quick Weapons & Placeable Items',
                style: const TextStyle(
                  color: AppTheme.accentGold,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Backpack Grid
            Expanded(
              child: GridView.builder(
                itemCount: widget.inventory.slots.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 82,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemBuilder: (context, index) {
                  final InventoryItem? item = widget.inventory.slots[index];
                  final ItemDefinition? def =
                      item != null ? ItemCatalog.get(item.itemId) : null;
                  final bool isHotbar = index < 6;
                  final bool isSelected = _selectedSlot == index;
                  final bool isSwapSource = _pendingSwapSlot == index;

                  final Color borderColor = isSwapSource
                      ? AppTheme.staminaGreen
                      : (isSelected
                          ? AppTheme.accentGold
                          : (isHotbar
                              ? AppTheme.thirstBlue.withValues(alpha: 0.65)
                              : Colors.white12));

                  return GestureDetector(
                    onTap: () => _onSlotTap(index),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.accentGold.withValues(alpha: 0.16)
                            : AppTheme.panelDark,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: borderColor,
                          width: (isSelected || isSwapSource) ? 2.0 : 1.2,
                        ),
                      ),
                      child: Stack(
                        children: [
                          if (item != null)
                            Center(
                              child: ItemArtworkWidget(
                                itemId: item.itemId,
                                size: 38,
                              ),
                            ),
                          if (isHotbar)
                            Positioned(
                              left: 5,
                              top: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppTheme.thirstBlue
                                      .withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  'H${index + 1}',
                                  style: const TextStyle(
                                    color: AppTheme.thirstBlue,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          if (def != null && def.placeablePropType != null)
                            const Positioned(
                              right: 5,
                              top: 4,
                              child: Icon(
                                Icons.add_location_alt,
                                size: 12,
                                color: AppTheme.staminaGreen,
                              ),
                            ),
                          if (item != null && item.quantity > 1)
                            Positioned(
                              right: 6,
                              bottom: 4,
                              child: Text(
                                '${item.quantity}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Selected Item Action & Hotbar Assignment Bar
            if (selectedItem != null && selectedDef != null)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.panelDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.accentGold),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        ItemArtworkWidget(
                            itemId: selectedItem.itemId, size: 36),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${selectedDef.name} (x${selectedItem.quantity})',
                                style: const TextStyle(
                                  color: AppTheme.accentGold,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              if (selectedDef.attackDamage > 0)
                                Text(
                                  'Weapon / Tool Damage: +${selectedDef.attackDamage.round()}',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 11),
                                )
                              else if (selectedDef.placeablePropType != null)
                                const Text(
                                  'Placeable Structure — Tap Place or assign to Hotbar',
                                  style: TextStyle(
                                      color: AppTheme.staminaGreen,
                                      fontSize: 11),
                                ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.thirstBlue,
                            side: const BorderSide(color: AppTheme.thirstBlue),
                          ),
                          onPressed: () {
                            setState(() {
                              _pendingSwapSlot = _selectedSlot;
                            });
                          },
                          child: const Text('MOVE',
                              style: TextStyle(fontWeight: FontWeight.w900)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                selectedDef.placeablePropType != null
                                    ? AppTheme.staminaGreen
                                    : AppTheme.accentGold,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: _activateSelectedSlot,
                          child: Text(
                            selectedDef.placeablePropType != null
                                ? 'PLACE'
                                : (selectedDef.attackDamage > 0
                                    ? 'EQUIP'
                                    : 'USE'),
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          const Text(
                            'Put in Hotbar: ',
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.bold),
                          ),
                          for (int h = 0; h < 6; h++)
                            Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: InkWell(
                                onTap: () => _assignSelectedToHotbar(h),
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _selectedSlot == h
                                        ? AppTheme.accentGold
                                        : Colors.black38,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: AppTheme.borderGold),
                                  ),
                                  child: Text(
                                    'Slot ${h + 1}',
                                    style: TextStyle(
                                      color: _selectedSlot == h
                                          ? Colors.black
                                          : Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}