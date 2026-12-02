import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../assets/game_sprite_bank.dart';
import '../../audio/sound_manager.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback? onReplayTutorial;

  const SettingsScreen({super.key, this.onReplayTutorial});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SoundManager _sound = SoundManager.instance;
  final GameSpriteBank _sprites = GameSpriteBank.instance;
  bool _syncingSprites = false;

  Future<void> _reSyncSprites() async {
    if (_syncingSprites) return;
    setState(() => _syncingSprites = true);
    await _sprites.initializeAndSync(forceRefresh: true);
    if (mounted) {
      setState(() => _syncingSprites = false);
    }
  }

  Future<void> _resetTutorialFlag() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('infinite_realms_has_seen_tutorial_v1');
    if (widget.onReplayTutorial != null && mounted) {
      Navigator.of(context).pop();
      widget.onReplayTutorial!();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<GameLanguage>(
      valueListenable: AppStrings.languageNotifier,
      builder: (context, currentLang, _) {
        return Scaffold(
          backgroundColor: AppTheme.bgDark,
          appBar: AppBar(
            backgroundColor: AppTheme.panelDark,
            elevation: 0,
            title: Text(
              AppStrings.tr('settings'),
              style: const TextStyle(
                color: AppTheme.accentGold,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 520),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.panelDark,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.borderGold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.tr('language'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                        SegmentedButton<GameLanguage>(
                          segments: const [
                            ButtonSegment<GameLanguage>(
                              value: GameLanguage.english,
                              label: Text('English'),
                            ),
                            ButtonSegment<GameLanguage>(
                              value: GameLanguage.hinglish,
                              label: Text('Hinglish'),
                            ),
                          ],
                          selected: {currentLang},
                          onSelectionChanged: (selection) {
                            AppStrings.setLanguage(selection.first);
                          },
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white12, height: 22),

                    _VolumeSliderRow(
                      label: AppStrings.tr('master_vol'),
                      value: _sound.masterVolume,
                      onChanged: (v) {
                        setState(() => _sound.masterVolume = v);
                        _sound.syncBgmPlayback();
                      },
                    ),
                    _VolumeSliderRow(
                      label: AppStrings.tr('sfx_vol'),
                      value: _sound.sfxVolume,
                      onChanged: (v) {
                        setState(() => _sound.sfxVolume = v);
                        _sound.playSfx(GameSound.pickup);
                      },
                    ),
                    _VolumeSliderRow(
                      label: AppStrings.tr('bgm_vol'),
                      value: _sound.bgmVolume,
                      onChanged: (v) {
                        setState(() => _sound.bgmVolume = v);
                        _sound.syncBgmPlayback();
                      },
                    ),

                    const SizedBox(height: 6),
                    ValueListenableBuilder<bool>(
                      valueListenable: _sound.mutedNotifier,
                      builder: (context, muted, _) {
                        return SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            AppStrings.tr('mute_all'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          value: muted,
                          activeThumbColor: AppTheme.accentGold,
                          onChanged: (_) => _sound.toggleMute(),
                        );
                      },
                    ),

                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppStrings.tr('audio_pack_status'),
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11.5),
                          ),
                          Text(
                            '${_sound.customLoadedCount}/${_sound.totalSoundCount} Custom',
                            style: const TextStyle(
                              color: AppTheme.staminaGreen,
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: ValueListenableBuilder<int>(
                              valueListenable: _sprites.loadedCountNotifier,
                              builder: (context, count, _) {
                                return Text(
                                  'HD Sprite Textures: $count/${_sprites.totalSpriteCount} Cached',
                                  style: const TextStyle(
                                    color: AppTheme.thirstBlue,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                );
                              },
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _syncingSprites ? null : _reSyncSprites,
                            icon: const Icon(Icons.refresh,
                                size: 15, color: AppTheme.accentGold),
                            label: Text(
                              _syncingSprites ? 'SYNCING...' : 'REFRESH',
                              style: const TextStyle(
                                color: AppTheme.accentGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Divider(color: Colors.white12, height: 22),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.accentGold,
                          side: const BorderSide(color: AppTheme.borderGold),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: _resetTutorialFlag,
                        icon: const Icon(Icons.school, size: 18),
                        label: Text(AppStrings.tr('tutorial_reset')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VolumeSliderRow extends StatelessWidget {
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  const _VolumeSliderRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text(
              '${(value * 100).round()}%',
              style: const TextStyle(
                color: AppTheme.accentGold,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          activeColor: AppTheme.accentGold,
          inactiveColor: Colors.white12,
          onChanged: onChanged,
        ),
      ],
    );
  }
}