import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../core/config/game_config.dart';
import '../../models/world_chunk.dart';
import '../../models/world_prop.dart';
import '../../world/chunk_manager.dart';
import '../infinite_realms_game.dart';

class ChunkLayerComponent extends Component
    with HasGameReference<InfiniteRealmsGame> {
  final ChunkManager chunkManager;
  double _animTime = 0.0;

  // Reusable Paint objects to eliminate per-frame heap allocations
  final Paint _fill = Paint()..style = PaintingStyle.fill;
  final Paint _outline = Paint()
    ..color = const Color(0xFF0C1310).withValues(alpha: 0.88)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.65
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  final Paint _scaledOutline = Paint()
    ..color = const Color(0xFF0C1310).withValues(alpha: 0.88)
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;
  final Paint _barkLine = Paint()
    ..color = const Color(0xFF3A2210)
    ..strokeWidth = 1.2
    ..strokeCap = StrokeCap.round;
  final Paint _leafVein = Paint()
    ..color = const Color(0xFF80ED99).withValues(alpha: 0.65)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;
  final Paint _vinePaint = Paint()
    ..color = const Color(0xFF84A98C)
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;
  final Paint _ridgePaint = Paint()
    ..color = const Color(0xFF212529).withValues(alpha: 0.65)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..strokeCap = StrokeCap.round;
  final Paint _barBgPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.72);
  final Paint _barFillPaint = Paint()..color = const Color(0xFFF4C96B);

  // Pre-computed unit-radius scalloped canopy Paths (zero per-frame trig loops)
  static final Map<int, Path> _canopyTemplates = {};

  ChunkLayerComponent(this.chunkManager);

  static Path _getCanopyTemplate(int lobes, double bulge, int variantBucket) {
    final int key = lobes * 100 + variantBucket;
    return _canopyTemplates.putIfAbsent(key, () {
      final double phaseOffset = variantBucket * 0.62;
      final Path path = Path();
      const int steps = 32;
      for (int i = 0; i <= steps; i++) {
        final double t = (i / steps) * pi * 2;
        final double wave = sin(t * lobes + phaseOffset).abs();
        final double rAtAngle = 0.84 + bulge * wave;
        final double px = cos(t) * rAtAngle;
        final double py = sin(t) * rAtAngle * 0.92;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
      return path;
    });
  }

  void _drawCachedCanopy(
    Canvas canvas,
    Offset center,
    double radius,
    int lobes,
    double bulge,
    int variantBucket,
    Color fillColor, {
    bool withOutline = false,
  }) {
    final Path template = _getCanopyTemplate(lobes, bulge, variantBucket);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(radius, radius);
    _fill.color = fillColor;
    canvas.drawPath(template, _fill);
    if (withOutline) {
      _scaledOutline.strokeWidth = 1.65 / radius;
      canvas.drawPath(template, _scaledOutline);
    }
    canvas.restore();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _animTime += dt;
  }

  @override
  void render(Canvas canvas) {
    final Rect visibleRect = game.camera.visibleWorldRect.inflate(96.0);
    const double chunkSpan = GameConfig.chunkPixelSize;

    if (chunkManager.activeDungeon != null) {
      final dungeon = chunkManager.activeDungeon!;
      if (dungeon.cachedFloorPicture != null) {
        canvas.drawPicture(dungeon.cachedFloorPicture!);
      }
      for (final WorldProp prop in dungeon.props) {
        if (prop.isDestroyed) continue;
        if (!visibleRect.contains(Offset(prop.position.x, prop.position.y))) {
          continue;
        }
        _renderProp(canvas, prop);
      }
      return;
    }

    // Pass 1: Render only terrain chunks intersecting the camera viewport
    for (final WorldChunk chunk in chunkManager.activeChunks) {
      if (chunk.cachedTerrainPicture == null) continue;
      final Rect chunkRect = Rect.fromLTWH(
        chunk.worldLeft,
        chunk.worldTop,
        chunkSpan,
        chunkSpan,
      );
      if (!visibleRect.overlaps(chunkRect)) continue;

      canvas.save();
      canvas.translate(chunk.worldLeft, chunk.worldTop);
      canvas.drawPicture(chunk.cachedTerrainPicture!);
      canvas.restore();
    }

    // Pass 2: Render only props intersecting the camera viewport
    for (final WorldChunk chunk in chunkManager.activeChunks) {
      final Rect chunkRect = Rect.fromLTWH(
        chunk.worldLeft - 64.0,
        chunk.worldTop - 64.0,
        chunkSpan + 128.0,
        chunkSpan + 128.0,
      );
      if (!visibleRect.overlaps(chunkRect)) continue;

      for (final WorldProp prop in chunk.props) {
        if (prop.isDestroyed) continue;
        if (!visibleRect.contains(Offset(prop.position.x, prop.position.y))) {
          continue;
        }
        _renderProp(canvas, prop);
      }
    }
  }

  void _renderProp(Canvas canvas, WorldProp prop) {
    final double shake = prop.hitFlashTimer > 0
        ? sin(prop.hitFlashTimer * 65.0) * 3.5
        : 0.0;
    final double x = prop.position.x + shake;
    final double y = prop.position.y;
    final double r = prop.visualRadius;

    // Ground Contact Shadow
    _fill.color = Colors.black.withValues(alpha: 0.30);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x + 2, y + r * 0.56),
        width: r * 1.9,
        height: r * 0.86,
      ),
      _fill,
    );

    final double sway = sin(_animTime * 1.7 + prop.variantSeed) * 1.3;

    switch (prop.type) {
      case WorldPropType.oakTree:
        _renderOakTree(canvas, x, y, r, sway, prop.variantSeed);
        break;

      case WorldPropType.pineTree:
        _renderPineTree(canvas, x, y, r, sway);
        break;

      case WorldPropType.palmTree:
        _renderPalmTree(canvas, x, y, r, sway);
        break;

      case WorldPropType.swampTree:
        _renderSwampTree(canvas, x, y, r, sway);
        break;

      case WorldPropType.cactus:
        _renderCactus(canvas, x, y);
        break;

      case WorldPropType.stoneBoulder:
        _renderFacetedRock(
          canvas,
          x,
          y,
          r,
          seed: prop.variantSeed,
          darkColor: const Color(0xFF495057),
          midColor: const Color(0xFF6C757D),
          lightColor: const Color(0xFFADB5BD),
        );
        break;

      case WorldPropType.ironVein:
        _renderOreOutcrop(
          canvas,
          x,
          y,
          r,
          seed: prop.variantSeed,
          oreColor: const Color(0xFFD9824E),
          glintColor: const Color(0xFFFFB703),
        );
        break;

      case WorldPropType.goldVein:
        _renderOreOutcrop(
          canvas,
          x,
          y,
          r,
          seed: prop.variantSeed,
          oreColor: const Color(0xFFFFCA28),
          glintColor: Colors.white,
        );
        break;

      case WorldPropType.berryBush:
        _renderBerryBush(canvas, x, y, r, prop.variantSeed);
        break;

      case WorldPropType.treasureChest:
      case WorldPropType.storageChest:
        final bool isPlayerChest = prop.type == WorldPropType.storageChest;
        final RRect chestRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 28, height: 21),
          const Radius.circular(4),
        );
        _fill.color = prop.isOpened
            ? const Color(0xFF5C4033)
            : (isPlayerChest
                ? const Color(0xFF9C6644)
                : const Color(0xFF8B5A2B));
        canvas.drawRRect(chestRect, _fill);
        canvas.drawRRect(chestRect, _outline);

        _fill.color = prop.isOpened
            ? Colors.grey
            : (isPlayerChest
                ? const Color(0xFF4CC9F0)
                : const Color(0xFFFFB703));
        canvas.drawRect(
            Rect.fromCenter(center: Offset(x, y - 1), width: 28, height: 3.4),
            _fill);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, y - 1), width: 7.5, height: 7.5),
            const Radius.circular(2),
          ),
          _fill,
        );
        break;

      case WorldPropType.ancientPillar:
        _renderAncientMonolith(canvas, x, y);
        break;

      case WorldPropType.caveEntrance:
        _renderCaveEntrance(canvas, x, y, r);
        break;

      case WorldPropType.dungeonExit:
        _fill.color = const Color(0xFF4CC9F0).withValues(alpha: 0.25);
        canvas.drawCircle(Offset(x, y), r * 1.1, _fill);
        _fill.color = const Color(0xFFD4A373);
        canvas.drawRect(Rect.fromLTWH(x - 7, y - 14, 3, 28), _fill);
        canvas.drawRect(Rect.fromLTWH(x + 4, y - 14, 3, 28), _fill);
        for (double ry = -10; ry <= 10; ry += 6.5) {
          canvas.drawRect(Rect.fromLTWH(x - 7, y + ry, 14, 2.2), _fill);
        }
        break;

      case WorldPropType.campfire:
        final double flicker = sin(_animTime * 14.0) * 3.0;
        _fill.color = const Color(0xFFF77F00).withValues(alpha: 0.24);
        canvas.drawCircle(Offset(x, y), 36 + flicker, _fill);

        _fill.color = const Color(0xFF78828A);
        for (int i = 0; i < 6; i++) {
          final double a = i * pi / 3;
          canvas.drawCircle(
              Offset(x + cos(a) * 11, y + sin(a) * 9), 3.6, _fill);
        }
        _fill.color = const Color(0xFF5D3A1A);
        canvas.drawRect(
            Rect.fromCenter(center: Offset(x, y), width: 18, height: 4), _fill);
        canvas.drawRect(
            Rect.fromCenter(center: Offset(x, y), width: 4, height: 16), _fill);
        _fill.color = const Color(0xFFF77F00);
        canvas.drawCircle(Offset(x, y - 3 - flicker * 0.4), 7.8, _fill);
        _fill.color = const Color(0xFFFFF3B0);
        canvas.drawCircle(Offset(x, y - 4 - flicker * 0.3), 4.4, _fill);
        break;

      case WorldPropType.workbench:
        final RRect bench = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 34, height: 24),
          const Radius.circular(4),
        );
        _fill.color = const Color(0xFF6F4518);
        canvas.drawRRect(bench, _fill);
        canvas.drawRRect(bench, _outline);
        _fill.color = const Color(0xFFA47148);
        canvas.drawRect(
            Rect.fromCenter(center: Offset(x, y - 2), width: 30, height: 15),
            _fill);
        _fill.color = const Color(0xFF495057);
        canvas.drawRect(Rect.fromLTWH(x - 10, y - 6, 8, 6), _fill);
        _fill.color = const Color(0xFFE0B463);
        canvas.drawRect(Rect.fromLTWH(x + 3, y - 5, 7, 3), _fill);
        break;

      case WorldPropType.furnace:
        final RRect kiln = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y - 2), width: 30, height: 30),
          const Radius.circular(6),
        );
        _fill.color = const Color(0xFF495057);
        canvas.drawRRect(kiln, _fill);
        canvas.drawRRect(kiln, _outline);
        _fill.color = const Color(0xFF212529);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, y + 4), width: 14, height: 11),
            const Radius.circular(3),
          ),
          _fill,
        );
        _fill.color = const Color(0xFFFF6B35);
        canvas.drawCircle(Offset(x, y + 5), 4.5, _fill);
        break;

      case WorldPropType.woodenWall:
        final RRect wWall = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 44, height: 42),
          const Radius.circular(5),
        );
        _fill.color = const Color(0xFF7F4F24);
        canvas.drawRRect(wWall, _fill);
        canvas.drawRRect(wWall, _outline);
        _fill.color = const Color(0xFFA47148);
        canvas.drawRect(
            Rect.fromCenter(center: Offset(x, y - 3), width: 40, height: 12),
            _fill);
        canvas.drawRect(
            Rect.fromCenter(center: Offset(x, y + 10), width: 40, height: 10),
            _fill);
        break;

      case WorldPropType.stoneWall:
        final RRect sWall = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 44, height: 42),
          const Radius.circular(4),
        );
        _fill.color = const Color(0xFF5C677D);
        canvas.drawRRect(sWall, _fill);
        canvas.drawRRect(sWall, _outline);
        _fill.color = const Color(0xFF979DAC);
        canvas.drawRect(Rect.fromLTWH(x - 19, y - 16, 17, 12), _fill);
        canvas.drawRect(Rect.fromLTWH(x + 2, y - 16, 17, 12), _fill);
        canvas.drawRect(Rect.fromLTWH(x - 12, y - 1, 24, 12), _fill);
        break;

      case WorldPropType.woodenDoor:
        if (prop.isDoorOpen) {
          _fill.color = const Color(0xFF9C6644);
          canvas.drawRect(Rect.fromLTWH(x - 20, y - 18, 9, 36), _fill);
          _fill.color = const Color(0xFFF4C96B);
          canvas.drawCircle(Offset(x - 15, y), 2.5, _fill);
        } else {
          final RRect closedDoor = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x, y), width: 42, height: 18),
            const Radius.circular(4),
          );
          _fill.color = const Color(0xFF8B5A2B);
          canvas.drawRRect(closedDoor, _fill);
          canvas.drawRRect(closedDoor, _outline);
          _fill.color = const Color(0xFFF4C96B);
          canvas.drawCircle(Offset(x + 12, y), 3.0, _fill);
        }
        break;

      case WorldPropType.spikeTrap:
        final RRect trapBase = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: 36, height: 36),
          const Radius.circular(4),
        );
        _fill.color = const Color(0xFF5C4033);
        canvas.drawRRect(trapBase, _fill);
        canvas.drawRRect(trapBase, _outline);
        _fill.color = const Color(0xFFE2E8F0);
        for (int sy = -10; sy <= 10; sy += 10) {
          for (int sx = -10; sx <= 10; sx += 10) {
            canvas.drawCircle(Offset(x + sx, y + sy), 2.8, _fill);
          }
        }
        break;

      case WorldPropType.timberHouse:
        final RRect cabinBase = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y + 6), width: 82, height: 68),
          const Radius.circular(6),
        );
        _fill.color = const Color(0xFF7F4F24);
        canvas.drawRRect(cabinBase, _fill);
        canvas.drawRRect(cabinBase, _outline);

        _fill.color = const Color(0xFF9B2226);
        final Path roof = Path()
          ..moveTo(x, y - 42)
          ..lineTo(x - 46, y - 6)
          ..lineTo(x + 46, y - 6)
          ..close();
        canvas.drawPath(roof, _fill);
        canvas.drawPath(roof, _outline);

        _fill.color = const Color(0xFF582F0E);
        canvas.drawRect(Rect.fromLTWH(x - 8, y + 14, 16, 24), _fill);
        _fill.color = const Color(0xFFFFD166);
        canvas.drawRect(Rect.fromLTWH(x - 28, y + 8, 12, 12), _fill);
        canvas.drawRect(Rect.fromLTWH(x + 16, y + 8, 12, 12), _fill);
        break;
    }

    if (prop.isHarvestable && prop.health < prop.maxHealth) {
      const double barW = 32.0;
      const double barH = 4.5;
      final double ratio = (prop.health / prop.maxHealth).clamp(0.0, 1.0);
      final Rect bgRect = Rect.fromCenter(
        center: Offset(x, y - r - 12),
        width: barW,
        height: barH,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bgRect, const Radius.circular(2)),
        _barBgPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bgRect.left, bgRect.top, barW * ratio, barH),
          const Radius.circular(2),
        ),
        _barFillPaint,
      );
    }
  }

  void _renderOakTree(
    Canvas canvas,
    double x,
    double y,
    double r,
    double sway,
    int seed,
  ) {
    final Path trunk = Path()
      ..moveTo(x - 10, y + 15)
      ..quadraticBezierTo(x - 5.5, y + 7, x - 5.5, y - 3)
      ..lineTo(x + 5.5, y - 3)
      ..quadraticBezierTo(x + 5.5, y + 7, x + 10, y + 15)
      ..quadraticBezierTo(x, y + 17, x - 10, y + 15)
      ..close();
    _fill.color = const Color(0xFF5C3A1E);
    canvas.drawPath(trunk, _fill);
    canvas.drawPath(trunk, _outline);

    canvas.drawLine(Offset(x - 2, y), Offset(x - 3, y + 13), _barkLine);
    canvas.drawLine(Offset(x + 2, y + 1), Offset(x + 3, y + 13), _barkLine);

    final int bucket = seed.abs() % 8;
    final Offset cBase = Offset(x + sway * 0.4, y - 10);

    _drawCachedCanopy(
      canvas,
      cBase,
      r * 0.98,
      7,
      0.22,
      bucket,
      const Color(0xFF18442A),
      withOutline: true,
    );
    _drawCachedCanopy(
      canvas,
      Offset(cBase.dx - 1.5 + sway * 0.3, cBase.dy - 3.0),
      r * 0.80,
      6,
      0.20,
      (bucket + 1) % 8,
      const Color(0xFF2B6E44),
    );
    _drawCachedCanopy(
      canvas,
      Offset(cBase.dx - 3.0 + sway * 0.5, cBase.dy - 6.0),
      r * 0.54,
      5,
      0.18,
      (bucket + 2) % 8,
      const Color(0xFF4CA768),
    );

    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(cBase.dx - 5, cBase.dy - 7), width: 12, height: 8),
      pi * 1.1,
      pi * 0.65,
      false,
      _leafVein,
    );
  }

  void _renderSwampTree(
    Canvas canvas,
    double x,
    double y,
    double r,
    double sway,
  ) {
    final Path trunk = Path()
      ..moveTo(x - 11, y + 15)
      ..quadraticBezierTo(x - 6, y + 6, x - 6, y - 4)
      ..lineTo(x + 6, y - 4)
      ..quadraticBezierTo(x + 6, y + 6, x + 11, y + 15)
      ..close();
    _fill.color = const Color(0xFF3E352B);
    canvas.drawPath(trunk, _fill);
    canvas.drawPath(trunk, _outline);

    final Offset cBase = Offset(x + sway * 0.4, y - 11);
    _drawCachedCanopy(
      canvas,
      cBase,
      r * 0.96,
      8,
      0.24,
      1,
      const Color(0xFF2D4739),
      withOutline: true,
    );
    _drawCachedCanopy(
      canvas,
      Offset(cBase.dx - 2, cBase.dy - 4),
      r * 0.68,
      6,
      0.20,
      2,
      const Color(0xFF52796F),
    );

    for (final double vx in const [-11.0, -4.0, 5.0, 11.0]) {
      canvas.drawLine(
        Offset(x + vx + sway * 0.5, y - 3),
        Offset(x + vx + sway, y + 7),
        _vinePaint,
      );
    }
  }

  void _renderPineTree(
    Canvas canvas,
    double x,
    double y,
    double r,
    double sway,
  ) {
    _fill.color = const Color(0xFF4B321C);
    canvas.drawRect(
        Rect.fromCenter(center: Offset(x, y + 10), width: 9, height: 14),
        _fill);
    canvas.drawRect(
        Rect.fromCenter(center: Offset(x, y + 10), width: 9, height: 14),
        _outline);

    for (int tier = 0; tier < 3; tier++) {
      final double tierY = y - 1 - tier * 10;
      final double tierW = r * (1.62 - tier * 0.34);
      final double tipX = x + sway * (tier + 1) * 0.3;

      final Path bough = Path()
        ..moveTo(tipX, tierY - 18)
        ..lineTo(x - tierW * 0.52, tierY + 5)
        ..lineTo(x - tierW * 0.28, tierY + 2)
        ..lineTo(x - tierW * 0.14, tierY + 7)
        ..lineTo(x, tierY + 3)
        ..lineTo(x + tierW * 0.14, tierY + 7)
        ..lineTo(x + tierW * 0.28, tierY + 2)
        ..lineTo(x + tierW * 0.52, tierY + 5)
        ..close();

      _fill.color =
          tier == 0 ? const Color(0xFF173F32) : const Color(0xFF235947);
      canvas.drawPath(bough, _fill);
      canvas.drawPath(bough, _outline);

      _fill.color = const Color(0xFFF1FAEE);
      final Path snowCap = Path()
        ..moveTo(tipX, tierY - 18)
        ..lineTo(x - tierW * 0.26, tierY - 5)
        ..lineTo(x, tierY - 7)
        ..lineTo(x + tierW * 0.26, tierY - 5)
        ..close();
      canvas.drawPath(snowCap, _fill);
    }
  }

  void _renderPalmTree(
    Canvas canvas,
    double x,
    double y,
    double r,
    double sway,
  ) {
    final Path trunk = Path()
      ..moveTo(x - 5, y + 14)
      ..quadraticBezierTo(x - 7, y - 2, x - 3, y - 14)
      ..lineTo(x + 3, y - 14)
      ..quadraticBezierTo(x - 1, y - 2, x + 4, y + 14)
      ..close();
    _fill.color = const Color(0xFF8D5B3C);
    canvas.drawPath(trunk, _fill);
    canvas.drawPath(trunk, _outline);

    for (int i = 0; i < 6; i++) {
      final double angle = (i * pi * 2 / 6) + sway * 0.04;
      canvas.save();
      canvas.translate(x, y - 14);
      canvas.rotate(angle);
      final Path frond = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(r * 0.5, -7, r * 1.05, 1)
        ..quadraticBezierTo(r * 0.5, 5, 0, 0)
        ..close();
      _fill.color =
          i.isEven ? const Color(0xFF2D6A4F) : const Color(0xFF40916C);
      canvas.drawPath(frond, _fill);
      canvas.drawPath(frond, _outline);
      canvas.restore();
    }

    _fill.color = const Color(0xFF4A2C14);
    canvas.drawCircle(Offset(x - 2.5, y - 12), 2.8, _fill);
    canvas.drawCircle(Offset(x + 2.5, y - 12), 2.8, _fill);
  }

  void _renderCactus(Canvas canvas, double x, double y) {
    final RRect stem = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, y - 4), width: 11, height: 27),
      const Radius.circular(5.5),
    );
    _fill.color = const Color(0xFF2D6A4F);
    canvas.drawRRect(stem, _fill);
    canvas.drawRRect(stem, _outline);

    for (final int side in const [-1, 1]) {
      final RRect arm = RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(x + side * 7.5, y - 6 - side * 1.5),
            width: 8,
            height: 6),
        const Radius.circular(3),
      );
      canvas.drawRRect(arm, _fill);
      canvas.drawRRect(arm, _outline);
    }
    _fill.color = const Color(0xFFFF758F);
    canvas.drawCircle(Offset(x, y - 18), 3.0, _fill);
  }

  void _renderFacetedRock(
    Canvas canvas,
    double x,
    double y,
    double r, {
    required int seed,
    required Color darkColor,
    required Color midColor,
    required Color lightColor,
  }) {
    final double w = r * 1.05;
    final double h = r * 0.86;
    final double skew = ((seed % 5) - 2) * 1.5;

    final Path rockBody = Path()
      ..moveTo(x - w * 0.95, y + h * 0.35)
      ..lineTo(x - w * 0.78, y - h * 0.45)
      ..lineTo(x - w * 0.15 + skew, y - h * 0.92)
      ..lineTo(x + w * 0.68, y - h * 0.58)
      ..lineTo(x + w * 0.98, y + h * 0.22)
      ..lineTo(x + w * 0.52, y + h * 0.78)
      ..lineTo(x - w * 0.48, y + h * 0.82)
      ..close();

    _fill.color = midColor;
    canvas.drawPath(rockBody, _fill);

    final Path shadowPlane = Path()
      ..moveTo(x - w * 0.48, y + h * 0.82)
      ..lineTo(x + w * 0.05, y + h * 0.15)
      ..lineTo(x + w * 0.98, y + h * 0.22)
      ..lineTo(x + w * 0.52, y + h * 0.78)
      ..close();
    _fill.color = darkColor;
    canvas.drawPath(shadowPlane, _fill);

    final Path highlightPlane = Path()
      ..moveTo(x - w * 0.78, y - h * 0.45)
      ..lineTo(x - w * 0.15 + skew, y - h * 0.92)
      ..lineTo(x + w * 0.32, y - h * 0.32)
      ..lineTo(x - w * 0.28, y - h * 0.05)
      ..close();
    _fill.color = lightColor;
    canvas.drawPath(highlightPlane, _fill);

    canvas.drawPath(rockBody, _outline);

    canvas.drawLine(
      Offset(x - w * 0.28, y - h * 0.05),
      Offset(x + w * 0.05, y + h * 0.15),
      _ridgePaint,
    );
    canvas.drawLine(
      Offset(x + w * 0.05, y + h * 0.15),
      Offset(x + w * 0.32, y - h * 0.32),
      _ridgePaint,
    );

    final Path pebble = Path()
      ..moveTo(x + w * 0.78, y + h * 0.72)
      ..lineTo(x + w * 0.92, y + h * 0.48)
      ..lineTo(x + w * 1.15, y + h * 0.62)
      ..lineTo(x + w * 1.05, y + h * 0.86)
      ..close();
    _fill.color = darkColor;
    canvas.drawPath(pebble, _fill);
    canvas.drawPath(pebble, _outline);
  }

  void _renderOreOutcrop(
    Canvas canvas,
    double x,
    double y,
    double r, {
    required int seed,
    required Color oreColor,
    required Color glintColor,
  }) {
    _renderFacetedRock(
      canvas,
      x,
      y,
      r,
      seed: seed,
      darkColor: const Color(0xFF2B303A),
      midColor: const Color(0xFF495057),
      lightColor: const Color(0xFF6C757D),
    );

    const List<({double dx, double dy, double angle, double scale})> crystals = [
      (dx: -6, dy: -5, angle: -0.35, scale: 1.05),
      (dx: 5, dy: -4, angle: 0.40, scale: 0.95),
      (dx: -1, dy: 3, angle: 0.10, scale: 1.10),
    ];

    for (final c in crystals) {
      canvas.save();
      canvas.translate(x + c.dx, y + c.dy);
      canvas.rotate(c.angle);
      canvas.scale(c.scale, c.scale);

      final Path shard = Path()
        ..moveTo(0, -6.5)
        ..lineTo(4.2, -1.5)
        ..lineTo(3.0, 4.5)
        ..lineTo(-3.0, 4.5)
        ..lineTo(-4.2, -1.5)
        ..close();

      _fill.color = oreColor;
      canvas.drawPath(shard, _fill);
      canvas.drawPath(shard, _outline);

      _fill.color = glintColor;
      canvas.drawPath(
        Path()
          ..moveTo(0, -6.5)
          ..lineTo(2.0, -1.5)
          ..lineTo(0, 2.0)
          ..lineTo(-2.0, -1.5)
          ..close(),
        _fill,
      );
      canvas.restore();
    }
  }

  void _renderBerryBush(
    Canvas canvas,
    double x,
    double y,
    double r,
    int seed,
  ) {
    final int bucket = seed.abs() % 8;

    _drawCachedCanopy(
      canvas,
      Offset(x, y + 1),
      r * 0.96,
      7,
      0.25,
      bucket,
      const Color(0xFF1B4332),
      withOutline: true,
    );
    _drawCachedCanopy(
      canvas,
      Offset(x - 1, y - 2),
      r * 0.68,
      5,
      0.22,
      (bucket + 1) % 8,
      const Color(0xFF40916C),
    );

    const List<Offset> berryOffsets = [
      Offset(-5.5, -1.5),
      Offset(5.2, -2.0),
      Offset(-1.5, 4.2),
      Offset(3.8, 3.5),
      Offset(-0.5, -5.2),
    ];

    for (final Offset delta in berryOffsets) {
      final Offset bPos = Offset(x + delta.dx, y + delta.dy);
      _fill.color = const Color(0xFFE63946);
      canvas.drawCircle(bPos, 2.8, _fill);
      canvas.drawCircle(bPos, 2.8, _outline);
      _fill.color = Colors.white.withValues(alpha: 0.9);
      canvas.drawCircle(Offset(bPos.dx - 0.8, bPos.dy - 0.8), 0.9, _fill);
    }
  }

  void _renderAncientMonolith(Canvas canvas, double x, double y) {
    final Path base = Path()
      ..moveTo(x - 13, y + 11)
      ..lineTo(x - 10, y + 4)
      ..lineTo(x + 10, y + 4)
      ..lineTo(x + 13, y + 11)
      ..close();
    _fill.color = const Color(0xFF5C677D);
    canvas.drawPath(base, _fill);
    canvas.drawPath(base, _outline);

    final Path spire = Path()
      ..moveTo(x - 8, y + 4)
      ..lineTo(x - 6, y - 18)
      ..lineTo(x, y - 25)
      ..lineTo(x + 6, y - 18)
      ..lineTo(x + 8, y + 4)
      ..close();
    _fill.color = const Color(0xFF8A817C);
    canvas.drawPath(spire, _fill);
    canvas.drawPath(spire, _outline);

    _fill.color = const Color(0xFF4CC9F0).withValues(alpha: 0.35);
    canvas.drawCircle(Offset(x, y - 10), 7.5, _fill);
    _fill.color = const Color(0xFF4CC9F0);
    canvas.drawCircle(Offset(x, y - 10), 3.4, _fill);
  }

  void _renderCaveEntrance(Canvas canvas, double x, double y, double r) {
    final Path arch = Path()
      ..moveTo(x - r, y + 10)
      ..lineTo(x - r * 0.85, y - r * 0.55)
      ..lineTo(x - r * 0.25, y - r * 0.95)
      ..lineTo(x + r * 0.35, y - r * 0.90)
      ..lineTo(x + r * 0.90, y - r * 0.45)
      ..lineTo(x + r, y + 10)
      ..close();
    _fill.color = const Color(0xFF4A4E69);
    canvas.drawPath(arch, _fill);
    canvas.drawPath(arch, _outline);

    _fill.color = const Color(0xFF090C12);
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(x, y + 3), width: r * 1.15, height: r * 0.88),
      _fill,
    );
    _fill.color = const Color(0xFF4CC9F0).withValues(alpha: 0.45);
    canvas.drawCircle(Offset(x, y + 3), 4.5, _fill);
  }
}