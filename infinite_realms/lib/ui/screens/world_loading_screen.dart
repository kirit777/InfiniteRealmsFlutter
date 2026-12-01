import 'package:flutter/material.dart';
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
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 550), () {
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
    });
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
              const SizedBox(height: 16),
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