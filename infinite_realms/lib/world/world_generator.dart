import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../core/config/game_config.dart';
import '../core/utils/deterministic_noise.dart';
import '../models/biome_type.dart';
import '../models/world_chunk.dart';
import '../models/world_prop.dart';

class WorldGenerator {
  final int seed;
  final DeterministicNoise _noise;

  WorldGenerator(this.seed) : _noise = DeterministicNoise(seed);

  BiomeType sampleBiomeAtTile(int worldTileX, int worldTileY) {
    const double macroScale = 0.014;
    const double riverScale = 0.009;

    double elevation = _noise.fbm(
      worldTileX * macroScale,
      worldTileY * macroScale,
      octaves: 4,
      salt: 11,
    );

    final double moisture = _noise.fbm(
      worldTileX * macroScale * 1.15,
      worldTileY * macroScale * 1.15,
      octaves: 3,
      salt: 29,
    );

    final double temperature = _noise.fbm(
      worldTileX * macroScale * 0.85,
      worldTileY * macroScale * 0.85,
      octaves: 3,
      salt: 47,
    );

    final double riverValue = _noise.ridged(
      worldTileX * riverScale,
      worldTileY * riverScale,
      octaves: 2,
      salt: 83,
    );

    // Guarantee walkable lush clearing around world origin (0, 0)
    final double distFromOrigin =
        sqrt(worldTileX * worldTileX + worldTileY * worldTileY);
    if (distFromOrigin < GameConfig.safeSpawnRadiusTiles + 3) {
      final double blend =
          (distFromOrigin / (GameConfig.safeSpawnRadiusTiles + 3))
              .clamp(0.0, 1.0);
      elevation = elevation * blend + 0.52 * (1.0 - blend);
    }

    // Oceans & Lakes
    if (elevation < 0.25) return BiomeType.deepWater;
    if (elevation < 0.31) return BiomeType.shallowWater;
    if (elevation < 0.345) return BiomeType.beach;

    // Winding Rivers cutting through non-mountainous terrain
    if (distFromOrigin > GameConfig.safeSpawnRadiusTiles &&
        elevation < 0.72 &&
        riverValue > 0.935) {
      return riverValue > 0.968 ? BiomeType.deepWater : BiomeType.shallowWater;
    }

    // High Altitude Peaks
    if (elevation > 0.76 || (elevation > 0.66 && temperature < 0.32)) {
      return BiomeType.snowyMountains;
    }

    // Temperature + Moisture Biome Matrix
    if (temperature > 0.66 && moisture < 0.38) {
      return BiomeType.desert;
    }
    if (moisture > 0.68 && elevation < 0.48 && temperature > 0.38) {
      return BiomeType.swamp;
    }
    if (moisture > 0.52) {
      return BiomeType.forest;
    }

    return BiomeType.grassland;
  }

  WorldChunk generateChunk(ChunkCoord coord) {
    const int size = GameConfig.chunkSize;
    final int baseTileX = coord.x * size;
    final int baseTileY = coord.y * size;

    final List<List<BiomeType>> tiles = List.generate(
      size,
      (ly) => List.generate(
        size,
        (lx) => sampleBiomeAtTile(baseTileX + lx, baseTileY + ly),
      ),
    );

    final List<List<double>> detailMap = List.generate(
      size,
      (ly) => List.generate(
        size,
        (lx) => _noise.hash2D(baseTileX + lx, baseTileY + ly, 505),
      ),
    );

    final List<WorldProp> props = _generatePropsForChunk(coord, tiles);
    final ui.Picture terrainPicture =
        _bakeTerrainPicture(coord, tiles, detailMap);

    return WorldChunk(
      coord: coord,
      tiles: tiles,
      detailMap: detailMap,
      props: props,
      cachedTerrainPicture: terrainPicture,
    );
  }

  List<WorldProp> _generatePropsForChunk(
    ChunkCoord coord,
    List<List<BiomeType>> tiles,
  ) {
    final List<WorldProp> props = [];
    const int size = GameConfig.chunkSize;
    final int baseTileX = coord.x * size;
    final int baseTileY = coord.y * size;

    for (int ly = 0; ly < size; ly++) {
      for (int lx = 0; lx < size; lx++) {
        final int wx = baseTileX + lx;
        final int wy = baseTileY + ly;

        if (wx.abs() <= GameConfig.safeSpawnRadiusTiles &&
            wy.abs() <= GameConfig.safeSpawnRadiusTiles) {
          continue;
        }

        final BiomeType biome = tiles[ly][lx];
        if (biome == BiomeType.deepWater || biome == BiomeType.shallowWater) {
          continue;
        }

        final Random rng = _noise.randomAt(wx, wy, 909);
        final double roll = rng.nextDouble();
        final double jitterX = (rng.nextDouble() - 0.5) * 12.0;
        final double jitterY = (rng.nextDouble() - 0.5) * 12.0;

        final Vector2 pos = Vector2(
          (wx + 0.5) * GameConfig.tileSize + jitterX,
          (wy + 0.5) * GameConfig.tileSize + jitterY,
        );

        final String id = 'prop_${wx}_$wy';
        final int variant = rng.nextInt(10000);

        switch (biome) {
          case BiomeType.forest:
            if (roll < 0.145) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.oakTree,
                position: pos,
                collisionRadius: 16.0,
                visualRadius: 28.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 60,
              ));
            } else if (roll < 0.18) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.berryBush,
                position: pos,
                collisionRadius: 11.0,
                visualRadius: 15.0,
                isSolid: false,
                variantSeed: variant,
                maxHealth: 20,
              ));
            } else if (roll < 0.195) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.stoneBoulder,
                position: pos,
                collisionRadius: 16.0,
                visualRadius: 20.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 80,
              ));
            } else if (roll > 0.996) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.treasureChest,
                position: pos,
                collisionRadius: 14.0,
                visualRadius: 16.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 999,
              ));
            }
            break;

          case BiomeType.grassland:
            if (roll < 0.055) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.oakTree,
                position: pos,
                collisionRadius: 16.0,
                visualRadius: 27.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 60,
              ));
            } else if (roll < 0.078) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.berryBush,
                position: pos,
                collisionRadius: 11.0,
                visualRadius: 14.0,
                isSolid: false,
                variantSeed: variant,
                maxHealth: 20,
              ));
            } else if (roll < 0.095) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.stoneBoulder,
                position: pos,
                collisionRadius: 16.0,
                visualRadius: 19.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 80,
              ));
            } else if (roll > 0.9965 && roll <= 0.9985) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.ancientPillar,
                position: pos,
                collisionRadius: 15.0,
                visualRadius: 22.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 999,
              ));
            } else if (roll > 0.9985) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.caveEntrance,
                position: pos,
                collisionRadius: 22.0,
                visualRadius: 26.0,
                isSolid: false,
                variantSeed: variant,
                maxHealth: 999,
              ));
            }
            break;

          case BiomeType.snowyMountains:
            if (roll < 0.07) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.pineTree,
                position: pos,
                collisionRadius: 14.0,
                visualRadius: 26.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 65,
              ));
            } else if (roll < 0.125) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.stoneBoulder,
                position: pos,
                collisionRadius: 17.0,
                visualRadius: 21.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 90,
              ));
            } else if (roll < 0.155) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.ironVein,
                position: pos,
                collisionRadius: 17.0,
                visualRadius: 21.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 110,
              ));
            } else if (roll < 0.165) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.goldVein,
                position: pos,
                collisionRadius: 17.0,
                visualRadius: 21.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 130,
              ));
            } else if (roll > 0.9975) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.caveEntrance,
                position: pos,
                collisionRadius: 22.0,
                visualRadius: 26.0,
                isSolid: false,
                variantSeed: variant,
                maxHealth: 999,
              ));
            }
            break;

          case BiomeType.desert:
            if (roll < 0.045) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.cactus,
                position: pos,
                collisionRadius: 11.0,
                visualRadius: 17.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 35,
              ));
            } else if (roll < 0.068) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.stoneBoulder,
                position: pos,
                collisionRadius: 16.0,
                visualRadius: 20.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 80,
              ));
            } else if (roll > 0.996) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.treasureChest,
                position: pos,
                collisionRadius: 14.0,
                visualRadius: 16.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 999,
              ));
            }
            break;

          case BiomeType.swamp:
            if (roll < 0.095) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.swampTree,
                position: pos,
                collisionRadius: 15.0,
                visualRadius: 26.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 55,
              ));
            } else if (roll < 0.115) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.stoneBoulder,
                position: pos,
                collisionRadius: 15.0,
                visualRadius: 18.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 75,
              ));
            }
            break;

          case BiomeType.beach:
            if (roll < 0.03) {
              props.add(WorldProp(
                id: id,
                type: WorldPropType.palmTree,
                position: pos,
                collisionRadius: 13.0,
                visualRadius: 26.0,
                isSolid: true,
                variantSeed: variant,
                maxHealth: 50,
              ));
            }
            break;

          case BiomeType.deepWater:
          case BiomeType.shallowWater:
            break;
        }
      }
    }

    props.sort((a, b) => a.position.y.compareTo(b.position.y));
    return props;
  }

  /// Pre-renders all 256 terrain tiles of a chunk into a single GPU Picture
  /// with rich mosaic tile depth, dappled lighting, and multi-petal flora.
  ui.Picture _bakeTerrainPicture(
    ChunkCoord coord,
    List<List<BiomeType>> tiles,
    List<List<double>> detailMap,
  ) {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    final Paint paint = Paint()..style = PaintingStyle.fill;
    const double ts = GameConfig.tileSize;
    const int size = GameConfig.chunkSize;
    final int baseTileX = coord.x * size;
    final int baseTileY = coord.y * size;

    for (int ly = 0; ly < size; ly++) {
      for (int lx = 0; lx < size; lx++) {
        final BiomeType biome = tiles[ly][lx];
        final double detail = detailMap[ly][lx];
        final double left = lx * ts;
        final double top = ly * ts;
        final Rect rect = Rect.fromLTWH(left, top, ts + 0.5, ts + 0.5);

        final bool checkerEven = ((baseTileX + lx + baseTileY + ly) & 1) == 0;

        if (biome == BiomeType.grassland || biome == BiomeType.forest) {
          final Color darkEmerald = biome == BiomeType.forest
              ? const Color(0xFF1A4726)
              : const Color(0xFF21572E);
          final Color richEmerald = biome == BiomeType.forest
              ? const Color(0xFF245E32)
              : const Color(0xFF2D723D);
          final Color sunlitEmerald = biome == BiomeType.forest
              ? const Color(0xFF2F7740)
              : const Color(0xFF398C4B);

          final Color tileBase = checkerEven
              ? Color.lerp(darkEmerald, richEmerald, detail)!
              : Color.lerp(richEmerald, sunlitEmerald, detail)!;
          paint.color = tileBase;
          canvas.drawRect(rect, paint);

          paint.color = Colors.white.withValues(alpha: checkerEven ? 0.03 : 0.06);
          canvas.drawRect(
            Rect.fromLTWH(left + 1, top + 1, ts - 2, ts - 2),
            paint,
          );

          if (detail < 0.17) {
            final double fx = left + ts * (0.28 + detail * 2.2);
            final double fy = top + ts * (0.32 + ((detail * 9) % 0.45));

            paint.color = const Color(0xFF14381D);
            canvas.drawOval(
              Rect.fromCenter(center: Offset(fx, fy + 2.5), width: 14, height: 6),
              paint,
            );
            paint.color = const Color(0xFF4CAF50);
            canvas.drawOval(
              Rect.fromCenter(
                  center: Offset(fx - 3, fy + 1.5), width: 8, height: 4),
              paint,
            );
            canvas.drawOval(
              Rect.fromCenter(
                  center: Offset(fx + 3, fy + 1.5), width: 8, height: 4),
              paint,
            );

            paint.color = detail < 0.08
                ? const Color(0xFFFFE66D)
                : const Color(0xFF9BE564);
            canvas.drawCircle(Offset(fx - 2.6, fy - 1.5), 2.1, paint);
            canvas.drawCircle(Offset(fx + 2.6, fy - 1.5), 2.1, paint);
            canvas.drawCircle(Offset(fx, fy - 3.2), 2.1, paint);
            paint.color = const Color(0xFFF77F00);
            canvas.drawCircle(Offset(fx, fy - 1.4), 1.3, paint);
          }
          continue;
        }

        Color blended = Color.lerp(biome.baseColor, biome.accentColor, detail)!;
        if (checkerEven) {
          blended = Color.lerp(blended, Colors.black, 0.05)!;
        }
        paint.color = blended;
        canvas.drawRect(rect, paint);

        switch (biome) {
          case BiomeType.desert:
            final Paint dunePaint = Paint()
              ..color = const Color(0xFFFFE5B4).withValues(alpha: 0.28)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0
              ..strokeCap = StrokeCap.round;
            final Path ripple = Path()
              ..moveTo(left + 6, top + ts * 0.55)
              ..quadraticBezierTo(left + ts * 0.5, top + ts * 0.38,
                  left + ts - 6, top + ts * 0.58);
            canvas.drawPath(ripple, dunePaint);
            break;

          case BiomeType.snowyMountains:
            if (detail > 0.68) {
              paint.color = const Color(0xFF8D99AE).withValues(alpha: 0.35);
              canvas.drawCircle(
                  Offset(left + ts * 0.4, top + ts * 0.5), 4.5, paint);
            }
            paint.color = Colors.white.withValues(alpha: 0.55);
            canvas.drawCircle(
                Offset(left + ts * 0.65, top + ts * 0.35), 2.0, paint);
            break;

          case BiomeType.swamp:
            if (detail > 0.58) {
              paint.color = const Color(0xFF1B3A2B).withValues(alpha: 0.45);
              canvas.drawOval(
                Rect.fromCenter(
                  center: Offset(left + ts * 0.5, top + ts * 0.5),
                  width: ts * 0.62,
                  height: ts * 0.36,
                ),
                paint,
              );
            }
            break;

          case BiomeType.shallowWater:
          case BiomeType.deepWater:
            final Paint wavePaint = Paint()
              ..color = Colors.white.withValues(
                  alpha: biome == BiomeType.shallowWater ? 0.22 : 0.12)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..strokeCap = StrokeCap.round;
            canvas.drawArc(
              Rect.fromLTWH(left + 8, top + ts * 0.35, ts - 16, 10),
              0.15,
              2.8,
              false,
              wavePaint,
            );
            break;

          case BiomeType.beach:
            if (detail > 0.72) {
              paint.color = const Color(0xFF8D99AE).withValues(alpha: 0.45);
              canvas.drawCircle(
                  Offset(left + ts * 0.45, top + ts * 0.52), 2.3, paint);
            }
            break;

          case BiomeType.grassland:
          case BiomeType.forest:
            break;
        }
      }
    }

    const double chunkPx = size * ts;
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, chunkPx, chunkPx),
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(chunkPx * 0.45, chunkPx * 0.45),
          chunkPx * 0.65,
          [
            const Color(0xFFFFF3B0).withValues(alpha: 0.08),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.14),
          ],
          const [0.0, 0.55, 1.0],
        ),
    );

    return recorder.endRecording();
  }
}