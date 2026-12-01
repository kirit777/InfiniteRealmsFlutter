import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../world/environment_controller.dart';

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

class WeatherOverlayComponent extends PositionComponent {
  final EnvironmentController environment;
  final List<_WeatherParticle> _particles = [];
  final Random _rng = Random(42);
  double _lightningFlash = 0.0;

  // Cached shaders & reusable paints (zero per-frame shader allocations)
  ui.Shader? _cachedVignetteShader;
  final Paint _vignettePaint = Paint();
  final Paint _ambientPaint = Paint();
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

  @override
  void render(Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    final Rect fullScreen = Offset.zero & Size(size.x, size.y);

    // 1. Day/Night Ambient Lighting
    final Color ambient = environment.ambientOverlayColor;
    if (ambient.a > 0.001) {
      _ambientPaint.color = ambient;
      canvas.drawRect(fullScreen, _ambientPaint);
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