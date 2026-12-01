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
  int _selectedSlot = 0;
  ItemCategory? _filterCategory;

  Widget _buildEquipmentCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.panelDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderGold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppStrings.tr('equipped_gear'),
            style: const TextStyle(
              color: AppTheme.accentGold,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          _EquipSlotTile(
            label: 'Main Hand',
            slotType: EquipSlotType.mainHand,
            item: widget.inventory.equipped[EquipSlotType.mainHand],
            onUnequip: () {
              final ok = widget.inventory.unequipToBackpack(
                EquipSlotType.mainHand,
                widget.playerState,
              );
              if (!ok) widget.onFeedback('Backpack full!');
            },
          ),
          const SizedBox(height: 6),
          _EquipSlotTile(
            label: 'Body Armor',
            slotType: EquipSlotType.armor,
            item: widget.inventory.equipped[EquipSlotType.armor],
            onUnequip: () {
              final ok = widget.inventory.unequipToBackpack(
                EquipSlotType.armor,
                widget.playerState,
              );
              if (!ok) widget.onFeedback('Backpack full!');
            },
          ),
          const SizedBox(height: 6),
          _EquipSlotTile(
            label: 'Relic Charm',
            slotType: EquipSlotType.accessory,
            item: widget.inventory.equipped[EquipSlotType.accessory],
            onUnequip: () {
              final ok = widget.inventory.unequipToBackpack(
                EquipSlotType.accessory,
                widget.playerState,
              );
              if (!ok) widget.onFeedback('Backpack full!');
            },
          ),
          const Divider(color: Colors.white12, height: 18),
          _StatRow(
            label: 'Attack Power',
            value: widget.inventory.attackDamage.toStringAsFixed(0),
          ),
          _StatRow(
            label: 'Armor Defense',
            value: widget.inventory.totalDefense.toStringAsFixed(0),
          ),
          _StatRow(
            label: 'Woodcutting',
            value:
                '${widget.inventory.woodcuttingMultiplier.toStringAsFixed(1)}x',
          ),
          _StatRow(
            label: 'Mining Power',
            value: '${widget.inventory.miningMultiplier.toStringAsFixed(1)}x',
          ),
          _StatRow(
            label: 'Move Speed',
            value: '${(widget.inventory.speedMultiplier * 100).round()}%',
          ),
        ],
      ),
    );
  }

  Widget _buildBackpackGridCard({required int crossAxisCount, required bool shrinkWrap}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.panelDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderGold),
      ),
      child: Column(
        mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _filterCategory == null,
                  onTap: () => setState(() => _filterCategory = null),
                ),
                _FilterChip(
                  label: 'Weapons & Tools',
                  selected: _filterCategory == ItemCategory.tool,
                  onTap: () =>
                      setState(() => _filterCategory = ItemCategory.tool),
                ),
                _FilterChip(
                  label: 'Consumables',
                  selected: _filterCategory == ItemCategory.consumable,
                  onTap: () =>
                      setState(() => _filterCategory = ItemCategory.consumable),
                ),
                _FilterChip(
                  label: 'Materials',
                  selected: _filterCategory == ItemCategory.material,
                  onTap: () =>
                      setState(() => _filterCategory = ItemCategory.material),
                ),
                _FilterChip(
                  label: 'Stations',
                  selected: _filterCategory == ItemCategory.placeable,
                  onTap: () =>
                      setState(() => _filterCategory = ItemCategory.placeable),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (shrinkWrap)
            _buildGrid(crossAxisCount: crossAxisCount, shrinkWrap: true)
          else
            Expanded(
              child:
                  _buildGrid(crossAxisCount: crossAxisCount, shrinkWrap: false),
            ),
        ],
      ),
    );
  }

  Widget _buildGrid({required int crossAxisCount, required bool shrinkWrap}) {
    return GridView.builder(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      itemCount: InventoryManager.backpackCapacity,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (context, index) {
        final InventoryItem? item = widget.inventory.slots[index];
        final ItemDefinition? def =
            item != null ? ItemCatalog.get(item.itemId) : null;

        final bool dimmed = _filterCategory != null &&
            def != null &&
            def.category != _filterCategory &&
            !(_filterCategory == ItemCategory.tool &&
                (def.category == ItemCategory.weapon ||
                    def.category == ItemCategory.armor ||
                    def.category == ItemCategory.accessory));

        return DragTarget<int>(
          onAcceptWithDetails: (details) {
            widget.inventory.moveOrSwapSlots(details.data, index);
            setState(() => _selectedSlot = index);
          },
          builder: (context, candidateData, _) {
            final bool isHovered = candidateData.isNotEmpty;
            final Widget cell = _BackpackSlotCell(
              item: item,
              def: def,
              isSelected: _selectedSlot == index,
              isHovered: isHovered,
              dimmed: dimmed,
              onTap: () => setState(() => _selectedSlot = index),
            );

            if (item == null || def == null) return cell;

            return Draggable<int>(
              data: index,
              feedback: Material(
                color: Colors.transparent,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppTheme.bgDark,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.accentGold, width: 2),
                  ),
                  child: Center(
                    child: ItemArtworkWidget(
                      itemId: def.id,
                      size: 36,
                    ),
                  ),
                ),
              ),
              childWhenDragging: Opacity(opacity: 0.35, child: cell),
              child: cell,
            );
          },
        );
      },
    );
  }

  Widget _buildInspectorCard(
    InventoryItem? selectedItem,
    ItemDefinition? selectedDef, {
    required bool compactMode,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.panelDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderGold),
      ),
      child: selectedItem == null || selectedDef == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  AppStrings.tr('select_slot_hint'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: compactMode ? MainAxisSize.min : MainAxisSize.max,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: selectedDef.iconColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: selectedDef.rarity.color),
                      ),
                      child: ItemArtworkWidget(
                        itemId: selectedDef.id,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedDef.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                          Text(
                            '${selectedDef.rarity.label} • x${selectedItem.quantity}',
                            style: TextStyle(
                              color: selectedDef.rarity.color,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  selectedDef.description,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                if (selectedDef.attackDamage > 0)
                  _StatRow(
                    label: 'Damage',
                    value: '+${selectedDef.attackDamage.round()}',
                  ),
                if (selectedDef.woodcuttingPower > 1.0)
                  _StatRow(
                    label: 'Woodcutting',
                    value: '${selectedDef.woodcuttingPower}x',
                  ),
                if (selectedDef.miningPower > 1.0)
                  _StatRow(
                    label: 'Mining',
                    value: '${selectedDef.miningPower}x',
                  ),
                if (selectedDef.defense > 0)
                  _StatRow(
                    label: 'Defense',
                    value: '+${selectedDef.defense.round()}',
                  ),
                if (selectedDef.healAmount > 0)
                  _StatRow(
                    label: 'Restores HP',
                    value: '+${selectedDef.healAmount.round()}',
                  ),
                if (selectedDef.hungerRestore > 0)
                  _StatRow(
                    label: 'Restores Hunger',
                    value: '+${selectedDef.hungerRestore.round()}',
                  ),
                if (selectedDef.thirstRestore != 0)
                  _StatRow(
                    label: 'Thirst Effect',
                    value:
                        '${selectedDef.thirstRestore > 0 ? '+' : ''}${selectedDef.thirstRestore.round()}',
                  ),
                if (selectedItem.durability != null &&
                    selectedDef.maxDurability > 0)
                  _StatRow(
                    label: 'Durability',
                    value:
                        '${selectedItem.durability}/${selectedDef.maxDurability}',
                  ),
                if (compactMode)
                  const SizedBox(height: 12)
                else
                  const Spacer(),
                if (selectedDef.isEquippable ||
                    selectedDef.isConsumable ||
                    selectedDef.isPlaceable)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentGold,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () {
                        if (selectedDef.isPlaceable) {
                          Navigator.of(context).pop();
                          widget.onPlaceProp(_selectedSlot);
                        } else {
                          final res = widget.inventory.activateSlot(
                            _selectedSlot,
                            widget.playerState,
                          );
                          widget.onFeedback(res.message);
                        }
                      },
                      child: Text(
                        selectedDef.isEquippable
                            ? AppStrings.tr('equip_gear_btn')
                            : (selectedDef.isPlaceable
                                ? AppStrings.tr('place_world_btn')
                                : AppStrings.tr('consume_btn')),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white60,
                      side: const BorderSide(color: Colors.white24),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    onPressed: () {
                      widget.inventory.dropOneFromSlot(_selectedSlot);
                    },
                    child: Text(
                      AppStrings.tr('discard_btn'),
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.panelDark,
        elevation: 0,
        title: Text(
          AppStrings.tr('backpack_title'),
          style: const TextStyle(
            color: AppTheme.accentGold,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text(
                '${widget.playerState.gold}G',
                style: const TextStyle(
                  color: AppTheme.accentGold,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bool isNarrow = constraints.maxWidth < 760;

          return AnimatedBuilder(
            animation: widget.inventory,
            builder: (context, _) {
              final InventoryItem? selectedItem =
                  widget.inventory.slots[_selectedSlot];
              final ItemDefinition? selectedDef = selectedItem != null
                  ? ItemCatalog.get(selectedItem.itemId)
                  : null;

              if (isNarrow) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildEquipmentCard(),
                      const SizedBox(height: 12),
                      _buildBackpackGridCard(
                          crossAxisCount: 6, shrinkWrap: true),
                      const SizedBox(height: 12),
                      _buildInspectorCard(selectedItem, selectedDef,
                          compactMode: true),
                    ],
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    SizedBox(width: 215, child: _buildEquipmentCard()),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildBackpackGridCard(
                          crossAxisCount: 6, shrinkWrap: false),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 225,
                      child: _buildInspectorCard(selectedItem, selectedDef,
                          compactMode: false),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _EquipSlotTile extends StatelessWidget {
  final String label;
  final EquipSlotType slotType;
  final InventoryItem? item;
  final VoidCallback onUnequip;

  const _EquipSlotTile({
    required this.label,
    required this.slotType,
    required this.item,
    required this.onUnequip,
  });

  @override
  Widget build(BuildContext context) {
    final ItemDefinition? def =
        item != null ? ItemCatalog.get(item!.itemId) : null;
    return InkWell(
      onTap: item != null ? onUnequip : null,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: def != null
                ? def.rarity.color.withValues(alpha: 0.7)
                : Colors.white12,
          ),
        ),
        child: Row(
          children: [
            if (def != null)
              ItemArtworkWidget(itemId: def.id, size: 24)
            else
              const Icon(Icons.shield_outlined,
                  color: Colors.white24, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: Colors.white54, fontSize: 9.5),
                  ),
                  Text(
                    def?.name ?? AppStrings.tr('empty_slot'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: def != null ? Colors.white : Colors.white38,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (def != null)
              const Icon(Icons.remove_circle_outline,
                  color: Colors.white38, size: 16),
          ],
        ),
      ),
    );
  }
}

class _BackpackSlotCell extends StatelessWidget {
  final InventoryItem? item;
  final ItemDefinition? def;
  final bool isSelected;
  final bool isHovered;
  final bool dimmed;
  final VoidCallback onTap;

  const _BackpackSlotCell({
    required this.item,
    required this.def,
    required this.isSelected,
    required this.isHovered,
    required this.dimmed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    double? durRatio;
    if (item != null &&
        item!.durability != null &&
        def != null &&
        def!.maxDurability > 0) {
      durRatio = (item!.durability! / def!.maxDurability).clamp(0.0, 1.0);
    }

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: dimmed ? 0.28 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            color: isHovered
                ? AppTheme.accentGold.withValues(alpha: 0.22)
                : Colors.black38,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: isSelected
                  ? AppTheme.accentGold
                  : (def != null
                      ? def!.rarity.color.withValues(alpha: 0.5)
                      : Colors.white12),
              width: isSelected ? 2.0 : 1.1,
            ),
          ),
          child: item == null || def == null
              ? const SizedBox.shrink()
              : Stack(
                  children: [
                    Center(
                      child: ItemArtworkWidget(itemId: def!.id, size: 28),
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
                    if (durRatio != null)
                      Positioned(
                        left: 5,
                        right: 5,
                        bottom: 4,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: durRatio,
                            minHeight: 3,
                            backgroundColor: Colors.white12,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              durRatio > 0.35
                                  ? AppTheme.staminaGreen
                                  : AppTheme.healthRed,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        selected: selected,
        selectedColor: AppTheme.accentGold,
        backgroundColor: Colors.black26,
        labelStyle: TextStyle(
          color: selected ? Colors.black : Colors.white70,
          fontWeight: FontWeight.bold,
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;

  const _StatRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white60, fontSize: 11)),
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