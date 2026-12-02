import 'package:flutter/material.dart';
import '../../assets/game_sprite_bank.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import 'gameplay_screen.dart';

class WorldLoadingScreen extends StatefulWidget {
  final int saveSlot;
  final int worldSeed;
  final String worldName;
  final bool loadFromSave;

  const WorldLoadingScreen({
    super.key,
    this.saveSlot = 0,
    required this.worldSeed,
    required this.worldName,
    this.loadFromSave = false,
  });

  @override
  State<WorldLoadingScreen> createState() => _WorldLoadingScreenState();
}

class _WorldLoadingScreenState extends State<WorldLoadingScreen> {
  double _progress = 0.0;
  String _statusText = '';

  @override
  void initState() {
    super.initState();
    _prepareWorldAndAssets();
  }

  Future<void> _prepareWorldAndAssets() async {
    try {
      await GameSpriteBank.instance
          .initializeAndSync(
            onProgress: (done, total, currentKey) {
              if (!mounted) return;
              setState(() {
                _progress = total > 0 ? done / total : 1.0;
                _statusText = '$done / $total';
              });
            },
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}

    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameplayScreen(
          saveSlot: widget.saveSlot,
          worldSeed: widget.worldSeed,
          worldName: widget.worldName,
          loadFromSave: widget.loadFromSave,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppTheme.panelDark,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.borderGold),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppTheme.accentGold),
              const SizedBox(height: 18),
              Text(
                AppStrings.tr('loading_world'),
                style: const TextStyle(
                  color: AppTheme.accentGold,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${AppStrings.tr('slot_label')} ${widget.saveSlot + 1}  •  ${widget.worldName}  •  Seed: ${widget.worldSeed}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              if (_statusText.isNotEmpty) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _progress.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.staminaGreen),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sprite Textures: $_statusText',
                  style: const TextStyle(color: Colors.white54, fontSize: 10.5),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                AppStrings.tr('loading_tip'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 11.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}