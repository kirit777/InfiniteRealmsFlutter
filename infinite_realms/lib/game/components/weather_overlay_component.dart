import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/loot_drop.dart';
import '../../models/world_chunk.dart';
import '../../models/world_prop.dart';
import '../../world/environment_controller.dart';
import '../infinite_realms_game.dart';

class _WeatherParticle {
  double x;
  double y;
  double speedY;
  double speedX;
  double length;

  _WeatherParticle({
    required this.x,
    required this.y,
    required this.speedY,
    required this.speedX,
    required this.length,
  });
}

class _ScreenLightSource {
  final Offset center;
  final double radius;
  final double intensity;

  const _ScreenLightSource({
    required this.center,
    required this.radius,
    required this.intensity,
  });
}

class WeatherOverlayComponent extends PositionComponent
    with HasGameReference<InfiniteRealmsGame> {
  final EnvironmentController environment;
  final List<_WeatherParticle> _particles = [];
  final Random _rng = Random(42);
  double _lightningFlash = 0.0;
  double _flickerTime = 0.0;

  ui.Shader? _cachedVignetteShader;
  final Paint _vignettePaint = Paint();
  final Paint _ambientPaint = Paint();
  final Paint _cutoutPaint = Paint()..blendMode = BlendMode.dstOut;
  final Paint _warmTintPaint = Paint();
  final Paint _fogPaint = Paint()
    ..color = const Color(0xFFCFD8DC).withValues(alpha: 0.26);
  final Paint _rainPaint = Paint()
    ..color = const Color(0xFFA8DADC).withValues(alpha: 0.44)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..strokeCap = StrokeCap.round;
  final Paint _snowPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.80)
    ..strokeWidth = 4.2
    ..strokeCap = StrokeCap.round;
  final Paint _flashPaint = Paint();
  final Paint _darkLeaf = Paint()..color = const Color(0xFF1B4332);
  final Paint _midLeaf = Paint()..color = const Color(0xFF40916C);
  final Paint _brightLeaf = Paint()..color = const Color(0xFF80ED99);

  WeatherOverlayComponent(this.environment) : super(priority: 100);

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
    if (size.x > 0 && size.y > 0) {
      final Offset center = Offset(size.x * 0.5, size.y * 0.5);
      _cachedVignetteShader = ui.Gradient.radial(
        center,
        max(size.x, size.y) * 0.72,
        [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.28),
        ],
        const [0.55, 1.0],
      );
      _vignettePaint.shader = _cachedVignetteShader;
    }

    if (_particles.isEmpty) {
      for (int i = 0; i < 80; i++) {
        _particles.add(
          _WeatherParticle(
            x: _rng.nextDouble() * max(400, size.x),
            y: _rng.nextDouble() * max(400, size.y),
            speedY: 340 + _rng.nextDouble() * 250,
            speedX: -70 - _rng.nextDouble() * 45,
            length: 11 + _rng.nextDouble() * 11,
          ),
        );
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _flickerTime += dt;
    if (size.x <= 0 || size.y <= 0) return;

    final WeatherType w = environment.currentWeather;
    if (w == WeatherType.rain ||
        w == WeatherType.storm ||
        w == WeatherType.snow) {
      final double speedScale = w == WeatherType.snow
          ? 0.24
          : (w == WeatherType.storm ? 1.35 : 1.0);
      for (final _WeatherParticle p in _particles) {
        p.x += p.speedX * speedScale * dt;
        p.y += p.speedY * speedScale * dt;
        if (p.y > size.y) {
          p.y = -15;
          p.x = _rng.nextDouble() * size.x;
        }
        if (p.x < 0) p.x += size.x;
        if (p.x > size.x) p.x -= size.x;
      }
    }

    if (w == WeatherType.storm) {
      if (_lightningFlash > 0) {
        _lightningFlash = max(0.0, _lightningFlash - dt * 3.5);
      } else if (_rng.nextDouble() < dt * 0.14) {
        _lightningFlash = 0.55;
      }
    } else {
      _lightningFlash = 0.0;
    }
  }

  List<_ScreenLightSource> _collectNightLightSources() {
    final Rect visibleWorld = game.camera.visibleWorldRect;
    if (visibleWorld.width <= 0 || visibleWorld.height <= 0) {
      return const [];
    }

    final double scaleX = size.x / visibleWorld.width;
    final double scaleY = size.y / visibleWorld.height;
    final Rect queryWorld = visibleWorld.inflate(220.0);

    Offset toScreen(double wx, double wy) => Offset(
          (wx - visibleWorld.left) * scaleX,
          (wy - visibleWorld.top) * scaleY,
        );

    final double flicker = sin(_flickerTime * 12.0) * 6.0;
    final List<_ScreenLightSource> lights = [];

    // 1. Hero's personal lantern / ember relic aura
    final bool hasEmberRelic = game.inventory.equipped.values
        .any((item) => item?.itemId == 'ember_relic');
    final bool holdingFireKit =
        game.hudNotifier.value?.pendingKitName?.toLowerCase().contains('campfire') ??
            false;
    final double heroLightWorldR =
        (hasEmberRelic || holdingFireKit) ? 165.0 : 95.0;
    lights.add(
      _ScreenLightSource(
        center: toScreen(
            game.playerState.position.x, game.playerState.position.y),
        radius: heroLightWorldR * scaleX + flicker * 0.4,
        intensity: (hasEmberRelic || holdingFireKit) ? 0.92 : 0.65,
      ),
    );

    // 2. Active Campfires, Smelting Furnaces & Lit Cabins in the world
    Iterable<WorldProp> propsToCheck;
    if (game.chunkManager.activeDungeon != null) {
      propsToCheck = game.chunkManager.activeDungeon!.props;
    } else {
      propsToCheck = game.chunkManager.activeChunks.expand((WorldChunk c) => c.props);
    }

    for (final WorldProp prop in propsToCheck) {
      if (prop.isDestroyed) continue;
      if (!queryWorld.contains(Offset(prop.position.x, prop.position.y))) {
        continue;
      }

      if (prop.type == WorldPropType.campfire) {
        lights.add(
          _ScreenLightSource(
            center: toScreen(prop.position.x, prop.position.y),
            radius: 195.0 * scaleX + flicker,
            intensity: 0.98,
          ),
        );
      } else if (prop.type == WorldPropType.furnace) {
        lights.add(
          _ScreenLightSource(
            center: toScreen(prop.position.x, prop.position.y),
            radius: 150.0 * scaleX + flicker * 0.7,
            intensity: 0.90,
          ),
        );
      } else if (prop.type == WorldPropType.timberHouse) {
        lights.add(
          _ScreenLightSource(
            center: toScreen(prop.position.x, prop.position.y + 8),
            radius: 135.0 * scaleX,
            intensity: 0.78,
          ),
        );
      }
    }

    // 3. Dropped fire items (Campfire Kits / Ember Relics) on the ground
    for (final LootDrop drop in game.lootDrops) {
      if (drop.itemId == 'campfire_kit' || drop.itemId == 'ember_relic') {
        if (!queryWorld.contains(Offset(drop.position.x, drop.position.y))) {
          continue;
        }
        lights.add(
          _ScreenLightSource(
            center: toScreen(drop.position.x, drop.position.y),
            radius: 90.0 * scaleX + flicker * 0.5,
            intensity: 0.80,
          ),
        );
      }
    }

    return lights;
  }

  @override
  void render(Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    final Rect fullScreen = Offset.zero & Size(size.x, size.y);

    // 1. Day/Night Ambient Darkness with Real Light Cutouts for Campfires & Fire Items
    final Color ambient = environment.ambientOverlayColor;
    if (ambient.a > 0.02) {
      final List<_ScreenLightSource> lights = _collectNightLightSources();
      canvas.saveLayer(fullScreen, Paint());
      _ambientPaint.color = ambient;
      canvas.drawRect(fullScreen, _ambientPaint);

      for (final _ScreenLightSource light in lights) {
        _cutoutPaint.shader = ui.Gradient.radial(
          light.center,
          max(12.0, light.radius),
          [
            Colors.black.withValues(alpha: light.intensity),
            Colors.black.withValues(alpha: light.intensity * 0.45),
            Colors.transparent,
          ],
          const [0.0, 0.52, 1.0],
        );
        canvas.drawCircle(light.center, light.radius, _cutoutPaint);
      }
      canvas.restore();

      // Warm golden-amber firelight glow inside illuminated zones
      for (final _ScreenLightSource light in lights) {
        _warmTintPaint.shader = ui.Gradient.radial(
          light.center,
          max(12.0, light.radius * 0.85),
          [
            const Color(0xFFFFB703)
                .withValues(alpha: ambient.a * 0.28 * light.intensity),
            const Color(0xFFF77F00)
                .withValues(alpha: ambient.a * 0.12 * light.intensity),
            Colors.transparent,
          ],
          const [0.0, 0.55, 1.0],
        );
        canvas.drawCircle(light.center, light.radius * 0.85, _warmTintPaint);
      }
    }

    // 2. Batched Weather Precipitation
    final WeatherType w = environment.currentWeather;
    if (w == WeatherType.fog) {
      canvas.drawRect(fullScreen, _fogPaint);
    } else if (w == WeatherType.rain || w == WeatherType.storm) {
      final Path rainBatch = Path();
      for (final _WeatherParticle p in _particles) {
        rainBatch.moveTo(p.x, p.y);
        rainBatch.lineTo(p.x + p.speedX * 0.025, p.y + p.length);
      }
      canvas.drawPath(rainBatch, _rainPaint);
    } else if (w == WeatherType.snow) {
      final List<Offset> pts = [
        for (final _WeatherParticle p in _particles) Offset(p.x, p.y),
      ];
      canvas.drawPoints(ui.PointMode.points, pts, _snowPaint);
    }

    // 3. Cached Edge Vignette
    if (_cachedVignetteShader != null) {
      canvas.drawRect(fullScreen, _vignettePaint);
    }

    // 4. Overhanging Corner Foliage
    _renderEdgeFoliage(canvas, size.x, size.y);

    // 5. Storm Lightning Flash
    if (_lightningFlash > 0.01) {
      _flashPaint.color = Colors.white.withValues(alpha: _lightningFlash);
      canvas.drawRect(fullScreen, _flashPaint);
    }
  }

  void _renderEdgeFoliage(Canvas canvas, double w, double h) {
    void drawLeafCluster(Offset origin, double baseAngle) {
      for (int i = -2; i <= 2; i++) {
        final double angle = baseAngle + i * 0.36;
        final double len = 18.0 + (2 - i.abs()) * 5.0;
        canvas.save();
        canvas.translate(origin.dx, origin.dy);
        canvas.rotate(angle);
        canvas.drawOval(Rect.fromLTWH(-4, -5, len + 3, 10), _darkLeaf);
        canvas.drawOval(
          Rect.fromLTWH(-2, -3.5, len, 7),
          i.isEven ? _brightLeaf : _midLeaf,
        );
        canvas.restore();
      }
    }

    drawLeafCluster(Offset(w * 0.28, -4), pi * 0.5);
    drawLeafCluster(Offset(w * 0.72, -4), pi * 0.5);
    drawLeafCluster(Offset(w * 0.14, h + 4), -pi * 0.45);
    drawLeafCluster(Offset(w * 0.86, h + 4), -pi * 0.55);
  }
}