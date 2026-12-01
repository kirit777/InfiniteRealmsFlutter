import 'dart:math';
import 'package:flutter/material.dart';
import '../../l10n/app_strings.dart';
import '../../persistence/save_system.dart';
import '../theme/app_theme.dart';
import 'settings_screen.dart';
import 'world_loading_screen.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  final TextEditingController _nameController =
      TextEditingController(text: 'Aethelgard');
  final TextEditingController _seedController = TextEditingController();
  List<SavedWorldMetadata?> _slots =
      List<SavedWorldMetadata?>.filled(SaveSystem.maxSlots, null);
  int _selectedTargetSlot = 0;

  @override
  void initState() {
    super.initState();
    _randomizeSeed();
    _refreshSavedWorlds();
  }

  Future<void> _refreshSavedWorlds() async {
    final List<SavedWorldMetadata?> all = await SaveSystem.loadAllSlotMetadata();
    if (!mounted) return;
    setState(() {
      _slots = all;
      final int firstEmpty = _slots.indexWhere((s) => s == null);
      if (firstEmpty != -1) {
        _selectedTargetSlot = firstEmpty;
      }
    });
  }

  void _randomizeSeed() {
    final int randomSeed = 100000 + Random().nextInt(899999);
    _seedController.text = randomSeed.toString();
  }

  Future<void> _launchNewWorld() async {
    final String rawSeed = _seedController.text.trim();
    final int seed = int.tryParse(rawSeed) ?? rawSeed.hashCode.abs();
    final String worldName = _nameController.text.trim().isEmpty
        ? 'Unnamed Realm'
        : _nameController.text.trim();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorldLoadingScreen(
          saveSlot: _selectedTargetSlot,
          worldSeed: seed,
          worldName: worldName,
          loadFromSave: false,
        ),
      ),
    );
    _refreshSavedWorlds();
  }

  Future<void> _continueSavedSlot(SavedWorldMetadata meta) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorldLoadingScreen(
          saveSlot: meta.slotIndex,
          worldSeed: meta.worldSeed,
          worldName: meta.worldName,
          loadFromSave: true,
        ),
      ),
    );
    _refreshSavedWorlds();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _seedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<GameLanguage>(
      valueListenable: AppStrings.languageNotifier,
      builder: (context, currentLang, _) {
        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.2,
                colors: [
                  Color(0xFF1A2942),
                  Color(0xFF090E18),
                ],
              ),
            ),
            child: SafeArea(
              child: Stack(
                children: [
                  // Top-Right Language Switcher & Settings Button
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SegmentedButton<GameLanguage>(
                            style: SegmentedButton.styleFrom(
                              backgroundColor: AppTheme.panelDark,
                              selectedBackgroundColor: AppTheme.accentGold,
                              selectedForegroundColor: Colors.black,
                              foregroundColor: Colors.white70,
                              visualDensity: VisualDensity.compact,
                            ),
                            segments: const [
                              ButtonSegment<GameLanguage>(
                                value: GameLanguage.english,
                                label: Text(
                                  'English',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              ButtonSegment<GameLanguage>(
                                value: GameLanguage.hinglish,
                                label: Text(
                                  'Hinglish',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                            selected: {currentLang},
                            onSelectionChanged: (sel) =>
                                AppStrings.setLanguage(sel.first),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: AppTheme.panelDark,
                              foregroundColor: AppTheme.accentGold,
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const SettingsScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.settings),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Responsive Two-Column Launcher (Saved Slots + New Realm Creator)
                  Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 52, 20, 16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 860),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // LEFT: 3 Independent Realm Save Slots
                            Expanded(
                              flex: 5,
                              child: Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: AppTheme.panelDark,
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                      color: AppTheme.borderGold, width: 1.4),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.bookmarks,
                                            size: 18,
                                            color: AppTheme.accentGold),
                                        const SizedBox(width: 8),
                                        Text(
                                          AppStrings.tr('save_slots_header'),
                                          style: const TextStyle(
                                            color: AppTheme.accentGold,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    ...List.generate(SaveSystem.maxSlots, (idx) {
                                      final SavedWorldMetadata? meta =
                                          _slots[idx];
                                      final bool isTarget =
                                          _selectedTargetSlot == idx;

                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: InkWell(
                                          onTap: () => setState(
                                              () => _selectedTargetSlot = idx),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: meta != null
                                                  ? AppTheme.staminaGreen
                                                      .withValues(alpha: 0.12)
                                                  : Colors.black26,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: isTarget
                                                    ? AppTheme.accentGold
                                                    : (meta != null
                                                        ? AppTheme.staminaGreen
                                                            .withValues(
                                                                alpha: 0.65)
                                                        : Colors.white12),
                                                width: isTarget ? 1.8 : 1.1,
                                              ),
                                            ),
                                            child: meta == null
                                                ? Row(
                                                    children: [
                                                      Text(
                                                        '${AppStrings.tr('slot_label')} ${idx + 1}: ',
                                                        style: const TextStyle(
                                                          color: AppTheme
                                                              .accentGold,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                      Expanded(
                                                        child: Text(
                                                          AppStrings.tr(
                                                              'empty_save_slot'),
                                                          style:
                                                              const TextStyle(
                                                            color:
                                                                Colors.white54,
                                                            fontSize: 11.5,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  )
                                                : Row(
                                                    children: [
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              '${AppStrings.tr('slot_label')} ${idx + 1} • ${meta.worldName} (LV.${meta.playerLevel})',
                                                              style:
                                                                  const TextStyle(
                                                                color: Colors
                                                                    .white,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 12.5,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                height: 2),
                                                            Text(
                                                              'Day ${meta.dayCount} • ${meta.gold}G • Seed ${meta.worldSeed}',
                                                              style:
                                                                  const TextStyle(
                                                                color: AppTheme
                                                                    .accentGold,
                                                                fontSize: 11,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      ElevatedButton(
                                                        style: ElevatedButton
                                                            .styleFrom(
                                                          backgroundColor:
                                                              AppTheme
                                                                  .staminaGreen,
                                                          foregroundColor:
                                                              Colors.black,
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal:
                                                                      12,
                                                                  vertical: 8),
                                                          minimumSize:
                                                              Size.zero,
                                                          tapTargetSize:
                                                              MaterialTapTargetSize
                                                                  .shrinkWrap,
                                                        ),
                                                        onPressed: () =>
                                                            _continueSavedSlot(
                                                                meta),
                                                        child: Text(
                                                          AppStrings.tr(
                                                              'continue_world'),
                                                          style:
                                                              const TextStyle(
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      IconButton(
                                                        tooltip: AppStrings.tr(
                                                            'delete_save'),
                                                        onPressed: () async {
                                                          await SaveSystem
                                                              .deleteSaveSlot(
                                                                  idx);
                                                          _refreshSavedWorlds();
                                                        },
                                                        icon: const Icon(
                                                          Icons.delete_outline,
                                                          size: 19,
                                                          color:
                                                              AppTheme.healthRed,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),

                            // RIGHT: New Realm Generator Card
                            Expanded(
                              flex: 5,
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: AppTheme.panelDark,
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                      color: AppTheme.accentGold, width: 1.5),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.explore,
                                      size: 40,
                                      color: AppTheme.accentGold,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      AppStrings.tr('app_title'),
                                      style: const TextStyle(
                                        color: AppTheme.accentGold,
                                        fontSize: 23,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 2.4,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      AppStrings.tr('app_subtitle'),
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: _nameController,
                                      style:
                                          const TextStyle(color: Colors.white),
                                      decoration: InputDecoration(
                                        labelText: AppStrings.tr('realm_name'),
                                        labelStyle: const TextStyle(
                                            color: Colors.white70),
                                        filled: true,
                                        fillColor: Colors.black26,
                                        isDense: true,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _seedController,
                                            style: const TextStyle(
                                                color: Colors.white),
                                            decoration: InputDecoration(
                                              labelText:
                                                  AppStrings.tr('world_seed'),
                                              labelStyle: const TextStyle(
                                                  color: Colors.white70),
                                              filled: true,
                                              fillColor: Colors.black26,
                                              isDense: true,
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton.filled(
                                          style: IconButton.styleFrom(
                                            backgroundColor:
                                                AppTheme.accentGold,
                                            foregroundColor: Colors.black,
                                            padding: const EdgeInsets.all(12),
                                          ),
                                          onPressed: _randomizeSeed,
                                          icon: const Icon(Icons.casino),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppTheme.accentGold,
                                          foregroundColor: Colors.black,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 13),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        onPressed: _launchNewWorld,
                                        icon: const Icon(
                                            Icons.play_arrow_rounded,
                                            size: 24),
                                        label: Text(
                                          '${AppStrings.tr('enter_world')} (${AppStrings.tr('slot_label')} ${_selectedTargetSlot + 1})',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}