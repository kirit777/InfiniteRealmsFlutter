import 'package:flutter/material.dart';
import '../../core/config/item_catalog.dart';
import '../../l10n/app_strings.dart';
import '../../models/item_model.dart';
import '../../models/npc_model.dart';
import '../../models/player_state.dart';
import '../../systems/inventory_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/item_artwork_widget.dart';

class MerchantShopScreen extends StatefulWidget {
  final NpcEntity merchant;
  final PlayerState playerState;
  final InventoryManager inventory;
  final void Function(String message) onFeedback;

  const MerchantShopScreen({
    super.key,
    required this.merchant,
    required this.playerState,
    required this.inventory,
    required this.onFeedback,
  });

  @override
  State<MerchantShopScreen> createState() => _MerchantShopScreenState();
}

class _MerchantShopScreenState extends State<MerchantShopScreen> {
  void _buyItem(String itemId) {
    final ItemDefinition def = ItemCatalog.get(itemId);
    final int price = (def.valueGold * 1.4).round();
    if (widget.playerState.gold < price) {
      widget.onFeedback(AppStrings.isHinglish
          ? 'Itna Gold nahi hai ($price G chahiye)'
          : 'Not enough Gold ($price G needed)');
      return;
    }

    final int leftover = widget.inventory.addItem(itemId, quantity: 1);
    if (leftover > 0) {
      widget.onFeedback(AppStrings.isHinglish
          ? 'Bag poora bhar gaya hai!'
          : 'Backpack is full!');
      return;
    }

    setState(() {
      widget.playerState.gold -= price;
    });
    widget.onFeedback(AppStrings.isHinglish
        ? '${def.name} ${price}G mein khareed liya!'
        : 'Purchased ${def.name} for ${price}G');
  }

  void _sellFromSlot(int slotIndex) {
    final InventoryItem? item = widget.inventory.slots[slotIndex];
    if (item == null) return;
    final ItemDefinition def = ItemCatalog.get(item.itemId);
    final int sellPrice = def.valueGold.clamp(1, 999);

    setState(() {
      widget.inventory.dropOneFromSlot(slotIndex);
      widget.playerState.gold += sellPrice;
    });
    widget.onFeedback(AppStrings.isHinglish
        ? '${def.name} +${sellPrice}G mein bech diya!'
        : 'Sold ${def.name} for +${sellPrice}G');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.panelDark,
        elevation: 0,
        title: Text(
          '${widget.merchant.name.toUpperCase()} — ${AppStrings.tr('npc_mira_title').toUpperCase()}',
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
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '${AppStrings.tr('your_gold')}: ${widget.playerState.gold}G',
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
                      '"${AppStrings.tr('npc_mira_line1')}"',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontStyle: FontStyle.italic,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.separated(
                        itemCount: widget.merchant.shopItemIds.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final String itemId =
                              widget.merchant.shopItemIds[index];
                          final ItemDefinition def = ItemCatalog.get(itemId);
                          final int price = (def.valueGold * 1.4).round();
                          final bool canAfford =
                              widget.playerState.gold >= price;

                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: Colors.black38,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color:
                                      def.rarity.color.withValues(alpha: 0.45)),
                            ),
                            child: Row(
                              children: [
                                ItemArtworkWidget(itemId: def.id, size: 30),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        def.name,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      Text(
                                        def.description,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: canAfford
                                        ? AppTheme.accentGold
                                        : Colors.white12,
                                    foregroundColor: canAfford
                                        ? Colors.black
                                        : Colors.white38,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                  ),
                                  onPressed:
                                      canAfford ? () => _buyItem(itemId) : null,
                                  child: Text(
                                    'BUY ${price}G',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
                  border: Border.all(color: AppTheme.borderGold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.tr('merchant_sell_header'),
                      style: const TextStyle(
                        color: AppTheme.accentGold,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: AnimatedBuilder(
                        animation: widget.inventory,
                        builder: (context, _) {
                          return GridView.builder(
                            itemCount: InventoryManager.backpackCapacity,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                            itemBuilder: (context, index) {
                              final InventoryItem? item =
                                  widget.inventory.slots[index];
                              final ItemDefinition? def = item != null
                                  ? ItemCatalog.get(item.itemId)
                                  : null;
                              return InkWell(
                                onTap: item != null
                                    ? () => _sellFromSlot(index)
                                    : null,
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white12),
                                  ),
                                  child: item == null || def == null
                                      ? const SizedBox.shrink()
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            ItemArtworkWidget(
                                                itemId: def.id, size: 22),
                                            const SizedBox(height: 2),
                                            Text(
                                              '+${def.valueGold}G',
                                              style: const TextStyle(
                                                color: AppTheme.accentGold,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              );
                            },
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