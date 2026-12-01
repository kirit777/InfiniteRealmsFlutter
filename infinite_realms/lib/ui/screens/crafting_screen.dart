import 'package:flutter/material.dart';
import '../../core/config/item_catalog.dart';
import '../../l10n/app_strings.dart';
import '../../models/item_model.dart';
import '../../systems/crafting_system.dart';
import '../../systems/inventory_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/item_artwork_widget.dart';

class CraftingScreen extends StatefulWidget {
  final InventoryManager inventory;
  final Set<CraftingStation> availableStations;
  final void Function(String message) onFeedback;

  const CraftingScreen({
    super.key,
    required this.inventory,
    required this.availableStations,
    required this.onFeedback,
  });

  @override
  State<CraftingScreen> createState() => _CraftingScreenState();
}

class _CraftingScreenState extends State<CraftingScreen> {
  CraftingStation _selectedStation = CraftingStation.hand;

  @override
  void initState() {
    super.initState();
    if (widget.availableStations.contains(CraftingStation.workbench)) {
      _selectedStation = CraftingStation.workbench;
    } else if (widget.availableStations.contains(CraftingStation.furnace)) {
      _selectedStation = CraftingStation.furnace;
    } else if (widget.availableStations.contains(CraftingStation.campfire)) {
      _selectedStation = CraftingStation.campfire;
    }
  }

  Widget _buildRecipeCard(CraftingRecipe recipe) {
    final ItemDefinition outDef = recipe.outputDef;
    final bool canCraft = CraftingSystem.canCraft(
      recipe,
      widget.inventory,
      widget.availableStations,
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.panelDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: canCraft ? AppTheme.accentGold : Colors.white12,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: outDef.iconColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: outDef.rarity.color),
            ),
            child: Center(
              child: ItemArtworkWidget(
                itemId: outDef.id,
                size: 30,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  recipe.outputQuantity > 1
                      ? '${outDef.name} x${recipe.outputQuantity}'
                      : outDef.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: recipe.ingredients.entries.map((entry) {
                    final ItemDefinition ingDef = ItemCatalog.get(entry.key);
                    final int have = widget.inventory.countOf(entry.key);
                    final bool enough = have >= entry.value;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: enough
                            ? AppTheme.staminaGreen.withValues(alpha: 0.18)
                            : AppTheme.healthRed.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ItemArtworkWidget(
                            itemId: ingDef.id,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${ingDef.name}: $have/${entry.value}',
                            style: TextStyle(
                              color: enough
                                  ? AppTheme.staminaGreen
                                  : AppTheme.healthRed,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: canCraft ? AppTheme.accentGold : Colors.white12,
              foregroundColor: canCraft ? Colors.black : Colors.white38,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: canCraft
                ? () {
                    final String? err = CraftingSystem.craft(
                      recipe,
                      widget.inventory,
                      widget.availableStations,
                    );
                    if (err != null) {
                      widget.onFeedback(err);
                    } else {
                      widget.onFeedback('Crafted ${outDef.name}!');
                    }
                  }
                : null,
            child: Text(
              AppStrings.tr('craft_btn'),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<CraftingRecipe> recipes = CraftingSystem.allRecipes
        .where((r) => r.station == _selectedStation)
        .toList();
    final bool stationUnlocked =
        widget.availableStations.contains(_selectedStation);

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.panelDark,
        elevation: 0,
        title: Text(
          AppStrings.tr('crafting_title'),
          style: const TextStyle(
            color: AppTheme.accentGold,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bool isNarrow = constraints.maxWidth < 680;

          return AnimatedBuilder(
            animation: widget.inventory,
            builder: (context, _) {
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    // Station Selector Tabs (Horizontally scrollable on narrow screens)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: CraftingStation.values.map((station) {
                          final bool active = _selectedStation == station;
                          final bool available =
                              widget.availableStations.contains(station);
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () =>
                                  setState(() => _selectedStation = station),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: active
                                      ? AppTheme.accentGold
                                      : AppTheme.panelDark,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: active
                                        ? AppTheme.accentGold
                                        : AppTheme.borderGold,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      station == CraftingStation.hand
                                          ? Icons.handyman
                                          : (station == CraftingStation.campfire
                                              ? Icons.local_fire_department
                                              : (station ==
                                                      CraftingStation.furnace
                                                  ? Icons.fireplace
                                                  : Icons.construction)),
                                      size: 16,
                                      color: active
                                          ? Colors.black
                                          : (available
                                              ? AppTheme.accentGold
                                              : Colors.white38),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      station.label.toUpperCase(),
                                      style: TextStyle(
                                        color: active
                                            ? Colors.black
                                            : Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    if (!available) ...[
                                      const SizedBox(width: 5),
                                      Icon(
                                        Icons.lock,
                                        size: 13,
                                        color: active
                                            ? Colors.black54
                                            : Colors.white38,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    if (!stationUnlocked)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.hungerAmber.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.hungerAmber),
                        ),
                        child: Text(
                          'Stand near a placed ${_selectedStation.label} to unlock these recipes (build one via BUILD / GHAR mode).',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 11.5),
                        ),
                      ),

                    const SizedBox(height: 12),

                    // Responsive Recipe List / Grid (Zero RenderFlex Overflow)
                    Expanded(
                      child: isNarrow
                          ? ListView.separated(
                              itemCount: recipes.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) =>
                                  _buildRecipeCard(recipes[index]),
                            )
                          : GridView.builder(
                              itemCount: recipes.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisExtent: 104,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 10,
                              ),
                              itemBuilder: (context, index) =>
                                  _buildRecipeCard(recipes[index]),
                            ),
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