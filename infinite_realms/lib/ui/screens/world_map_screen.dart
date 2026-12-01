import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../core/config/game_config.dart';
import '../../l10n/app_strings.dart';
import '../../models/biome_type.dart';
import '../../models/npc_model.dart';
import '../../systems/quest_manager.dart';
import '../theme/app_theme.dart';

class WorldMapScreen extends StatelessWidget {
  final String worldName;
  final int worldSeed;
  final List<List<Color>> mapColors;
  final Vector2 playerPos;
  final String biomeName;
  final List<NpcEntity> nearbyNpcs;
  final QuestManager questManager;
  final bool isInDungeon;
  final VoidCallback onFastTravelOrigin;

  const WorldMapScreen({
    super.key,
    required this.worldName,
    required this.worldSeed,
    required this.mapColors,
    required this.playerPos,
    required this.biomeName,
    required this.nearbyNpcs,
    required this.questManager,
    required this.isInDungeon,
    required this.onFastTravelOrigin,
  });

  @override
  Widget build(BuildContext context) {
    final int tileX = (playerPos.x / GameConfig.tileSize).floor();
    final int tileY = (playerPos.y / GameConfig.tileSize).floor();

    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        backgroundColor: AppTheme.panelDark,
        elevation: 0,
        title: Text(
          '${AppStrings.tr('world_atlas_title')} — ${worldName.toUpperCase()} (SEED: $worldSeed)',
          style: const TextStyle(
            color: AppTheme.accentGold,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.panelDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.accentGold, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CustomPaint(
                    painter: _FullWorldMapPainter(
                      mapColors: mapColors,
                      playerPos: playerPos,
                      npcs: nearbyNpcs,
                      isInDungeon: isInDungeon,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.panelDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderGold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppStrings.tr('region_label')}: $biomeName',
                      style: const TextStyle(
                        color: AppTheme.accentGold,
                        fontWeight: FontWeight.w900,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      '${AppStrings.tr('coordinates_label')}: ($tileX, $tileY)',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                    const Divider(color: Colors.white12, height: 18),
                    Text(
                      AppStrings.tr('biome_key'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        BiomeType.grassland,
                        BiomeType.forest,
                        BiomeType.desert,
                        BiomeType.swamp,
                        BiomeType.snowyMountains,
                        BiomeType.shallowWater,
                      ].map((b) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: b.baseColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              b.displayName.split(' ').last,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 10.5),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                    const Divider(color: Colors.white12, height: 18),
                    Text(
                      '${AppStrings.tr('discovered_landmarks')} (${questManager.discoveredLandmarkNames.length})',
                      style: const TextStyle(
                        color: AppTheme.thirstBlue,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: questManager.discoveredLandmarkNames.isEmpty
                          ? Text(
                              AppStrings.tr('landmarks_empty_hint'),
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 11),
                            )
                          : ListView.builder(
                              itemCount:
                                  questManager.discoveredLandmarkNames.length,
                              itemBuilder: (_, i) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '• ${questManager.discoveredLandmarkNames[i]}',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 11.5),
                                ),
                              ),
                            ),
                    ),
                    if (!isInDungeon)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentGold,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
                            onFastTravelOrigin();
                          },
                          icon: const Icon(Icons.my_location, size: 17),
                          label: Text(
                            AppStrings.tr('recall_sanctuary_btn'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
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
    );
  }
}

class _FullWorldMapPainter extends CustomPainter {
  final List<List<Color>> mapColors;
  final Vector2 playerPos;
  final List<NpcEntity> npcs;
  final bool isInDungeon;

  _FullWorldMapPainter({
    required this.mapColors,
    required this.playerPos,
    required this.npcs,
    required this.isInDungeon,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (mapColors.isEmpty) return;
    final int rows = mapColors.length;
    final int cols = mapColors[0].length;
    final double cellW = size.width / cols;
    final double cellH = size.height / rows;
    final Paint paint = Paint()..style = PaintingStyle.fill;

    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        paint.color = mapColors[y][x];
        canvas.drawRect(
          Rect.fromLTWH(x * cellW, y * cellH, cellW + 0.5, cellH + 0.5),
          paint,
        );
      }
    }

    if (!isInDungeon) {
      final int half = cols ~/ 2;
      for (final NpcEntity npc in npcs) {
        final double dxTiles =
            (npc.position.x - playerPos.x) / GameConfig.tileSize;
        final double dyTiles =
            (npc.position.y - playerPos.y) / GameConfig.tileSize;
        if (dxTiles.abs() <= half && dyTiles.abs() <= half) {
          final Offset pos = Offset(
            (half + dxTiles + 0.5) * cellW,
            (half + dyTiles + 0.5) * cellH,
          );
          canvas.drawCircle(pos, 5.5, Paint()..color = npc.accentColor);
          canvas.drawCircle(
            pos,
            5.5,
            Paint()
              ..color = Colors.black
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4,
          );
        }
      }
    }

    final Offset center = Offset(size.width * 0.5, size.height * 0.5);
    canvas.drawCircle(
      center,
      10,
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
    canvas.drawCircle(center, 5.5, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      5.5,
      Paint()
        ..color = AppTheme.healthRed
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _FullWorldMapPainter oldDelegate) => false;
}