import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../ui/widgets/item_artwork_widget.dart';
import 'sprite_cache_stub.dart'
    if (dart.library.io) 'sprite_cache_io.dart';

/// Manages 128x128 GPU `ui.Image` sprite textures for world props, structures,
/// enemies, bosses, dimensional rifts, HUD controls, and inventory items.
class GameSpriteBank {
  GameSpriteBank._();
  static final GameSpriteBank instance = GameSpriteBank._();

  static const String _prefRepoUrlKey = 'infinite_realms_sprite_repo_url_v5';
  static const int _spriteResolution = 128;

  static const List<String> _allSpriteKeys = [
    // World Trees & Flora
    'prop_oak_tree',
    'prop_pine_tree',
    'prop_palm_tree',
    'prop_swamp_tree',
    'prop_cactus',
    'prop_berry_bush',
    // Rocks, Ores & Landmarks
    'prop_stone_boulder',
    'prop_iron_vein',
    'prop_gold_vein',
    'prop_treasure_chest_closed',
    'prop_treasure_chest_open',
    'prop_runic_monolith',
    'prop_cave_entrance',
    'prop_dungeon_ladder',
    // Player-Built Structures
    'build_campfire',
    'build_workbench',
    'build_furnace',
    'build_storage_chest',
    'build_wooden_wall',
    'build_stone_wall',
    'build_wooden_door_closed',
    'build_wooden_door_open',
    'build_spike_trap',
    'build_timber_cabin',
    // Enemies & Biome Bosses
    'enemy_wild_boar',
    'enemy_timber_wolf',
    'enemy_dune_scorpion',
    'enemy_forest_bandit',
    'enemy_sand_raider',
    'enemy_mire_bogling',
    'enemy_frost_troll',
    'enemy_aether_stalker',
    'boss_ancient_treant',
    'boss_sand_wyrm',
    'boss_frost_yeti',
    'boss_magma_warden',
    // World VFX & HUD Sprites
    'fx_aether_rift',
    'fx_aether_rift_active',
    'ui_joystick_base',
    'ui_joystick_knob',
    // Inventory, Weapons & Placeable Items
    'item_wood',
    'item_stone',
    'item_fiber',
    'item_iron_ore',
    'item_gold_ore',
    'item_aether_shard',
    'item_iron_ingot',
    'item_gold_ingot',
    'item_iron_arrow',
    'item_wild_berries',
    'item_roasted_berries',
    'item_raw_fish',
    'item_cooked_fish',
    'item_healing_salve',
    'item_waterskin_full',
    'item_waterskin_empty',
    'item_rusty_sword',
    'item_iron_sword',
    'item_wooden_bow',
    'item_hunter_bow',
    'item_stone_axe',
    'item_iron_axe',
    'item_stone_pickaxe',
    'item_iron_pickaxe',
    'item_fishing_rod',
    'item_leather_tunic',
    'item_iron_chestplate',
    'item_swiftwind_charm',
    'item_ember_relic',
    'item_tide_relic',
    'item_campfire_kit',
    'item_workbench_kit',
  ];

  final Map<String, ui.Image> _textures = {};
  final ValueNotifier<int> loadedCountNotifier = ValueNotifier<int>(0);

  String _remoteBaseUrl = '';
  bool _initialized = false;

  String get remoteBaseUrl => _remoteBaseUrl;
  int get loadedCount => _textures.length;
  int get totalSpriteCount => _allSpriteKeys.length;

  ui.Image? getSprite(String key) => _textures[key];

  Future<void> setRemoteBaseUrl(String url) async {
    String clean = url.trim();
    if (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    _remoteBaseUrl = clean;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefRepoUrlKey, clean);
  }

  Future<void> initializeAndSync({
    bool forceRefresh = false,
    void Function(int completed, int total, String status)? onProgress,
  }) async {
    if (_initialized && !forceRefresh) return;
    _initialized = true;

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? savedUrl = prefs.getString(_prefRepoUrlKey);
    if (savedUrl != null) {
      _remoteBaseUrl = savedUrl;
    }

    if (forceRefresh) {
      await clearCachedSprites();
      _textures.clear();
      loadedCountNotifier.value = 0;
    }

    Set<String> bundledAssets = {};
    try {
      final AssetManifest manifest =
          await AssetManifest.loadFromAssetBundle(rootBundle);
      bundledAssets = manifest.listAssets().toSet();
    } catch (_) {}

    final int total = _allSpriteKeys.length;
    int done = 0;

    const int batchSize = 8;
    for (int i = 0; i < total; i += batchSize) {
      final int end = min(i + batchSize, total);
      final List<String> batch = _allSpriteKeys.sublist(i, end);

      await Future.wait(batch.map((key) async {
        try {
          if (!_textures.containsKey(key)) {
            final String fileName = '$key.png';
            Uint8List? bytes;

            final String assetPath = 'assets/images/sprites/$fileName';
            if (bundledAssets.contains(assetPath)) {
              try {
                final ByteData data = await rootBundle.load(assetPath);
                bytes = data.buffer.asUint8List();
              } catch (_) {}
            }

            if (!kIsWeb) {
              bytes ??= await readCachedSpriteBytes(fileName);
            }

            if (bytes == null && _remoteBaseUrl.isNotEmpty) {
              try {
                final NetworkAssetBundle remoteBundle =
                    NetworkAssetBundle(Uri.parse('$_remoteBaseUrl/'));
                final ByteData data = await remoteBundle
                    .load(fileName)
                    .timeout(const Duration(seconds: 3));
                bytes = data.buffer.asUint8List();
                if (!kIsWeb) {
                  await writeCachedSpriteBytes(fileName, bytes);
                }
              } catch (_) {}
            }

            if (bytes != null && bytes.isNotEmpty) {
              try {
                final ui.Image img = await _decodeUiImage(bytes);
                _textures[key] = img;
              } catch (_) {}
            }

            if (!_textures.containsKey(key)) {
              final ui.Image baked = await _bakeHdSpriteTexture(key);
              _textures[key] = baked;
              if (!kIsWeb) {
                try {
                  final ByteData? pngData =
                      await baked.toByteData(format: ui.ImageByteFormat.png);
                  if (pngData != null) {
                    await writeCachedSpriteBytes(
                        fileName, pngData.buffer.asUint8List());
                  }
                } catch (_) {}
              }
            }

            loadedCountNotifier.value = _textures.length;
          }
        } catch (_) {
        } finally {
          done++;
          onProgress?.call(done, total, key);
        }
      }));
    }
  }

  Future<ui.Image> _decodeUiImage(Uint8List bytes) {
    final Completer<ui.Image> completer = Completer<ui.Image>();
    ui.decodeImageFromList(bytes, completer.complete);
    return completer.future;
  }

  Future<ui.Image> _bakeHdSpriteTexture(String key) async {
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    const double s = _spriteResolution * 1.0;

    if (key.startsWith('item_')) {
      final String itemId = key.substring(5);
      ItemArtworkPainter.paintProceduralItem(
        canvas,
        const Rect.fromLTWH(10, 10, s - 20, s - 20),
        itemId,
      );
    } else if (key.startsWith('enemy_') || key.startsWith('boss_')) {
      _paintHdCreatureSprite(canvas, s, key);
    } else {
      _paintHdWorldSprite(canvas, s, key);
    }

    final ui.Picture picture = recorder.endRecording();
    final ui.Image image =
        await picture.toImage(_spriteResolution, _spriteResolution);
    picture.dispose();
    return image;
  }

  void _paintHdCreatureSprite(Canvas canvas, double s, String key) {
    final double cx = s * 0.5;
    final double cy = s * 0.54;
    final Paint outline = Paint()
      ..color = const Color(0xFF0A0E17).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    switch (key) {
      case 'enemy_wild_boar':
        _paintRealisticBoar(canvas, cx, cy, outline);
        break;
      case 'enemy_timber_wolf':
        _paintRealisticWolf(canvas, cx, cy, outline);
        break;
      case 'enemy_dune_scorpion':
        _paintRealisticScorpion(canvas, cx, cy, outline);
        break;
      case 'enemy_forest_bandit':
      case 'enemy_sand_raider':
      case 'enemy_aether_stalker':
        _paintRealisticHumanoidRaider(canvas, cx, cy, key, outline);
        break;
      case 'enemy_mire_bogling':
        _paintRealisticBogling(canvas, cx, cy, outline);
        break;
      case 'enemy_frost_troll':
        _paintRealisticFrostTroll(canvas, cx, cy, outline);
        break;
      case 'boss_ancient_treant':
      case 'boss_sand_wyrm':
      case 'boss_frost_yeti':
      case 'boss_magma_warden':
        _paintRealisticColossusBoss(canvas, cx, cy, key, outline);
        break;
    }
  }

  void _paintRealisticBoar(
      Canvas canvas, double cx, double cy, Paint outline) {
    final Paint legPaint = Paint()..color = const Color(0xFF2B1707);
    for (final Offset leg in [
      Offset(cx - 24, cy + 18),
      Offset(cx - 10, cy + 20),
      Offset(cx + 12, cy + 20),
      Offset(cx + 24, cy + 18),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: leg, width: 9, height: 18),
            const Radius.circular(3)),
        legPaint,
      );
    }

    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx - 38, cy - 4), width: 14, height: 14),
      0.4,
      4.4,
      false,
      Paint()
        ..color = const Color(0xFF3E2009)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    final Path torso = Path()
      ..moveTo(cx - 34, cy + 4)
      ..quadraticBezierTo(cx - 32, cy - 22, cx - 4, cy - 24)
      ..quadraticBezierTo(cx + 22, cy - 24, cx + 34, cy - 6)
      ..quadraticBezierTo(cx + 36, cy + 14, cx + 16, cy + 18)
      ..quadraticBezierTo(cx - 14, cy + 20, cx - 34, cy + 4)
      ..close();
    canvas.drawPath(
      torso,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx, cy - 24),
          Offset(cx, cy + 20),
          const [Color(0xFFA9714B), Color(0xFF6F4518), Color(0xFF38220F)],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawPath(torso, outline);

    final Path mane = Path()
      ..moveTo(cx - 20, cy - 21)
      ..lineTo(cx - 12, cy - 28)
      ..lineTo(cx - 4, cy - 23)
      ..lineTo(cx + 4, cy - 29)
      ..lineTo(cx + 12, cy - 22)
      ..lineTo(cx + 18, cy - 26)
      ..lineTo(cx + 22, cy - 18)
      ..close();
    canvas.drawPath(mane, Paint()..color = const Color(0xFF2B1707));

    final Rect snout =
        Rect.fromCenter(center: Offset(cx + 34, cy + 4), width: 16, height: 15);
    canvas.drawOval(snout, Paint()..color = const Color(0xFFD4A373));
    canvas.drawOval(snout, outline);
    canvas.drawCircle(
        Offset(cx + 36, cy + 2), 1.8, Paint()..color = const Color(0xFF2B1707));
    canvas.drawCircle(
        Offset(cx + 36, cy + 7), 1.8, Paint()..color = const Color(0xFF2B1707));

    final Path tusk = Path()
      ..moveTo(cx + 24, cy + 11)
      ..quadraticBezierTo(cx + 42, cy + 16, cx + 40, cy - 5)
      ..quadraticBezierTo(cx + 35, cy + 8, cx + 23, cy + 6)
      ..close();
    canvas.drawPath(
      tusk,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx + 24, cy + 10),
          Offset(cx + 40, cy - 5),
          const [Color(0xFFE5E5E5), Colors.white],
          const [0.0, 1.0],
        ),
    );
    canvas.drawPath(tusk, outline);

    canvas.drawCircle(
        Offset(cx + 20, cy - 7), 4.0, Paint()..color = const Color(0xFF1F1108));
    canvas.drawCircle(Offset(cx + 21, cy - 7), 2.5,
        Paint()..color = const Color(0xFFFF4D6D));
  }

  void _paintRealisticWolf(
      Canvas canvas, double cx, double cy, Paint outline) {
    final Path tail = Path()
      ..moveTo(cx - 26, cy + 2)
      ..quadraticBezierTo(cx - 48, cy - 10, cx - 50, cy + 6)
      ..quadraticBezierTo(cx - 38, cy + 14, cx - 24, cy + 9)
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFF334155));
    canvas.drawPath(tail, outline);

    for (final Offset leg in [
      Offset(cx - 22, cy + 17),
      Offset(cx - 10, cy + 19),
      Offset(cx + 12, cy + 19),
      Offset(cx + 23, cy + 17),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: leg, width: 8, height: 17),
            const Radius.circular(3)),
        Paint()..color = const Color(0xFF1E293B),
      );
    }

    final Path body = Path()
      ..moveTo(cx - 30, cy + 4)
      ..quadraticBezierTo(cx - 24, cy - 18, cx + 4, cy - 18)
      ..lineTo(cx + 24, cy - 16)
      ..lineTo(cx + 40, cy - 3)
      ..lineTo(cx + 38, cy + 7)
      ..lineTo(cx + 18, cy + 14)
      ..quadraticBezierTo(cx - 12, cy + 16, cx - 30, cy + 4)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx, cy - 18),
          Offset(cx, cy + 16),
          const [Color(0xFFCBD5E1), Color(0xFF64748B), Color(0xFF1E293B)],
          const [0.0, 0.52, 1.0],
        ),
    );
    canvas.drawPath(body, outline);

    final Path ruff = Path()
      ..moveTo(cx + 6, cy - 16)
      ..lineTo(cx + 16, cy - 6)
      ..lineTo(cx + 10, cy + 2)
      ..lineTo(cx + 20, cy + 11)
      ..lineTo(cx + 6, cy + 12)
      ..close();
    canvas.drawPath(
        ruff, Paint()..color = const Color(0xFFE2E8F0).withValues(alpha: 0.75));

    final Path ear = Path()
      ..moveTo(cx + 14, cy - 15)
      ..lineTo(cx + 18, cy - 29)
      ..lineTo(cx + 25, cy - 15)
      ..close();
    canvas.drawPath(ear, Paint()..color = const Color(0xFF334155));
    canvas.drawPath(ear, outline);

    canvas.drawCircle(
        Offset(cx + 40, cy - 2), 2.6, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(Offset(cx + 24, cy - 7), 2.8,
        Paint()..color = const Color(0xFFFACC15));
  }

  void _paintRealisticScorpion(
      Canvas canvas, double cx, double cy, Paint outline) {
    final Paint legStroke = Paint()
      ..color = const Color(0xFF451A03)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (final double dx in const [-12.0, -2.0, 8.0]) {
      canvas.drawLine(
          Offset(cx + dx, cy - 10), Offset(cx + dx - 6, cy - 26), legStroke);
      canvas.drawLine(
          Offset(cx + dx, cy + 10), Offset(cx + dx - 6, cy + 26), legStroke);
    }

    for (int i = 0; i < 4; i++) {
      final double tx = cx - 22 - i * 6.5;
      final double ty = cy - i * 6.5;
      final double r = 8.5 - i * 1.1;
      canvas.drawCircle(
        Offset(tx, ty),
        r,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(tx - 2, ty - 2),
            r * 1.2,
            const [Color(0xFFFBBF24), Color(0xFF92400E)],
            const [0.0, 1.0],
          ),
      );
      canvas.drawCircle(Offset(tx, ty), r, outline);
    }
    final Path stinger = Path()
      ..moveTo(cx - 43, cy - 22)
      ..lineTo(cx - 32, cy - 34)
      ..lineTo(cx - 36, cy - 18)
      ..close();
    canvas.drawPath(stinger, Paint()..color = const Color(0xFFEF4444));
    canvas.drawPath(stinger, outline);

    final Rect shell =
        Rect.fromCenter(center: Offset(cx, cy), width: 46, height: 34);
    canvas.drawOval(
      shell,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - 8, cy - 8),
          32,
          const [Color(0xFFFDE68A), Color(0xFFD97706), Color(0xFF78350F)],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawOval(shell, outline);

    for (final double sy in const [-1.0, 1.0]) {
      final Path claw = Path()
        ..moveTo(cx + 18, cy + sy * 10)
        ..quadraticBezierTo(cx + 38, cy + sy * 24, cx + 44, cy + sy * 12)
        ..lineTo(cx + 32, cy + sy * 11)
        ..lineTo(cx + 42, cy + sy * 6)
        ..quadraticBezierTo(cx + 28, cy + sy * 3, cx + 18, cy + sy * 10)
        ..close();
      canvas.drawPath(claw, Paint()..color = const Color(0xFFB45309));
      canvas.drawPath(claw, outline);
    }
  }

  void _paintRealisticHumanoidRaider(
      Canvas canvas, double cx, double cy, String key, Paint outline) {
    final bool isSand = key == 'enemy_sand_raider';
    final bool isAether = key == 'enemy_aether_stalker';

    final Color cloakLight = isAether
        ? const Color(0xFF8B5CF6)
        : (isSand ? const Color(0xFFD97706) : const Color(0xFFDC2626));
    final Color cloakDark = isAether
        ? const Color(0xFF2E1065)
        : (isSand ? const Color(0xFF78350F) : const Color(0xFF450A0A));
    final Color trimColor = isAether
        ? const Color(0xFF38BDF8)
        : (isSand ? const Color(0xFFFDE68A) : const Color(0xFF94A3B8));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(cx - 10, cy + 26), width: 11, height: 14),
          const Radius.circular(4)),
      Paint()..color = const Color(0xFF1E1B18),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(cx + 10, cy + 26), width: 11, height: 14),
          const Radius.circular(4)),
      Paint()..color = const Color(0xFF1E1B18),
    );

    final Path cloak = Path()
      ..moveTo(cx - 24, cy + 22)
      ..lineTo(cx - 20, cy - 8)
      ..quadraticBezierTo(cx, cy - 16, cx + 20, cy - 8)
      ..lineTo(cx + 24, cy + 22)
      ..quadraticBezierTo(cx, cy + 26, cx - 24, cy + 22)
      ..close();
    canvas.drawPath(
      cloak,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 20, cy - 12),
          Offset(cx + 22, cy + 24),
          [cloakLight, cloakDark],
          const [0.0, 1.0],
        ),
    );
    canvas.drawPath(cloak, outline);

    canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy + 10), width: 38, height: 6),
        Paint()..color = const Color(0xFF291D12));
    canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy + 10), width: 8, height: 8),
        Paint()..color = trimColor);

    final Path hood = Path()
      ..moveTo(cx - 16, cy - 6)
      ..quadraticBezierTo(cx - 16, cy - 28, cx, cy - 30)
      ..quadraticBezierTo(cx + 16, cy - 28, cx + 16, cy - 6)
      ..quadraticBezierTo(cx, cy - 2, cx - 16, cy - 6)
      ..close();
    canvas.drawPath(hood, Paint()..color = cloakDark);
    canvas.drawPath(hood, outline);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + 2, cy - 14), width: 20, height: 14),
      Paint()..color = const Color(0xFF090D16),
    );
    canvas.drawCircle(
        Offset(cx - 2, cy - 14), 2.3, Paint()..color = trimColor);
    canvas.drawCircle(
        Offset(cx + 6, cy - 14), 2.3, Paint()..color = trimColor);

    final Path blade = Path()
      ..moveTo(cx + 20, cy + 8)
      ..lineTo(cx + 44, cy - 14)
      ..lineTo(cx + 48, cy - 10)
      ..lineTo(cx + 25, cy + 12)
      ..close();
    canvas.drawPath(
      blade,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx + 20, cy + 8),
          Offset(cx + 48, cy - 12),
          [const Color(0xFF94A3B8), trimColor],
          const [0.0, 1.0],
        ),
    );
    canvas.drawPath(blade, outline);
  }

  void _paintRealisticBogling(
      Canvas canvas, double cx, double cy, Paint outline) {
    final Path body = Path()
      ..moveTo(cx - 28, cy + 16)
      ..quadraticBezierTo(cx - 30, cy - 20, cx, cy - 24)
      ..quadraticBezierTo(cx + 30, cy - 20, cx + 28, cy + 16)
      ..quadraticBezierTo(cx, cy + 24, cx - 28, cy + 16)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx - 10, cy - 12),
          36,
          const [Color(0xFFA3E635), Color(0xFF4D7C0F), Color(0xFF1A2E05)],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawPath(body, outline);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy - 22), width: 32, height: 10),
      Paint()..color = const Color(0xFF15803D),
    );
    canvas.drawCircle(Offset(cx - 8, cy - 6), 4.2,
        Paint()..color = const Color(0xFFFEF08A));
    canvas.drawCircle(Offset(cx + 9, cy - 6), 4.2,
        Paint()..color = const Color(0xFFFEF08A));
  }

  void _paintRealisticFrostTroll(
      Canvas canvas, double cx, double cy, Paint outline) {
    final Path torso = Path()
      ..moveTo(cx - 34, cy + 20)
      ..lineTo(cx - 38, cy - 12)
      ..quadraticBezierTo(cx, cy - 32, cx + 38, cy - 12)
      ..lineTo(cx + 34, cy + 20)
      ..close();
    canvas.drawPath(
      torso,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 34, cy - 28),
          Offset(cx + 34, cy + 22),
          const [Color(0xFFBAE6FD), Color(0xFF0284C7), Color(0xFF0C4A6E)],
          const [0.0, 0.52, 1.0],
        ),
    );
    canvas.drawPath(torso, outline);

    for (final double sx in const [-32.0, 32.0]) {
      final Path spike = Path()
        ..moveTo(cx + sx * 0.7, cy - 16)
        ..lineTo(cx + sx * 1.25, cy - 32)
        ..lineTo(cx + sx * 1.05, cy - 6)
        ..close();
      canvas.drawPath(spike, Paint()..color = const Color(0xFFE0F2FE));
      canvas.drawPath(spike, outline);
    }

    canvas.drawCircle(Offset(cx - 9, cy - 12), 4.0,
        Paint()..color = const Color(0xFFEF4444));
    canvas.drawCircle(Offset(cx + 9, cy - 12), 4.0,
        Paint()..color = const Color(0xFFEF4444));
  }

  void _paintRealisticColossusBoss(
      Canvas canvas, double cx, double cy, String key, Paint outline) {
    final Color cLight = key == 'boss_ancient_treant'
        ? const Color(0xFF86EFAC)
        : (key == 'boss_sand_wyrm'
            ? const Color(0xFFFDE047)
            : (key == 'boss_frost_yeti'
                ? const Color(0xFFBAE6FD)
                : const Color(0xFFFDA4AF)));
    final Color cMid = key == 'boss_ancient_treant'
        ? const Color(0xFF166534)
        : (key == 'boss_sand_wyrm'
            ? const Color(0xFFB45309)
            : (key == 'boss_frost_yeti'
                ? const Color(0xFF0369A1)
                : const Color(0xFFBE123C)));
    const Color cDark = Color(0xFF0F172A);

    canvas.drawCircle(
      Offset(cx, cy),
      54,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx, cy),
          54,
          [cLight.withValues(alpha: 0.42), Colors.transparent],
          const [0.35, 1.0],
        ),
    );

    final Path body = Path()
      ..moveTo(cx - 38, cy + 24)
      ..lineTo(cx - 44, cy - 12)
      ..lineTo(cx - 20, cy - 34)
      ..lineTo(cx + 20, cy - 34)
      ..lineTo(cx + 44, cy - 12)
      ..lineTo(cx + 38, cy + 24)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 40, cy - 34),
          Offset(cx + 40, cy + 26),
          [cLight, cMid, cDark],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawPath(body, outline);

    for (final double side in const [-1.0, 1.0]) {
      final Path horn = Path()
        ..moveTo(cx + side * 16, cy - 30)
        ..lineTo(cx + side * 36, cy - 48)
        ..lineTo(cx + side * 28, cy - 22)
        ..close();
      canvas.drawPath(horn, Paint()..color = const Color(0xFFFDE047));
      canvas.drawPath(horn, outline);
    }

    canvas.drawCircle(Offset(cx, cy + 4), 10, Paint()..color = cLight);
    canvas.drawCircle(
        Offset(cx - 12, cy - 15), 4.8, Paint()..color = Colors.white);
    canvas.drawCircle(
        Offset(cx + 12, cy - 15), 4.8, Paint()..color = Colors.white);
  }

  void _paintHdWorldSprite(Canvas canvas, double s, String key) {
    final Paint fill = Paint()..style = PaintingStyle.fill;
    final Paint softStroke = Paint()
      ..color = const Color(0xFF0A140E).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    switch (key) {
      case 'prop_oak_tree':
        _paintVolumeOakTree(canvas, s,
            trunkDark: const Color(0xFF3B2110),
            trunkLight: const Color(0xFF7F4F24),
            deepLeaf: const Color(0xFF10311E),
            midLeaf: const Color(0xFF23643B),
            brightLeaf: const Color(0xFF4CB963),
            rimHighlight: const Color(0xFF9EF01A));
        break;

      case 'prop_swamp_tree':
        _paintVolumeOakTree(canvas, s,
            trunkDark: const Color(0xFF2B241D),
            trunkLight: const Color(0xFF5C4E3C),
            deepLeaf: const Color(0xFF1D3329),
            midLeaf: const Color(0xFF3A5A40),
            brightLeaf: const Color(0xFF6B9080),
            rimHighlight: const Color(0xFFA3B18A),
            hangingVines: true);
        break;

      case 'prop_pine_tree':
        _paintVolumePineTree(canvas, s);
        break;

      case 'prop_palm_tree':
        _paintVolumePalmTree(canvas, s);
        break;

      case 'prop_cactus':
        _paintVolumeCactus(canvas, s);
        break;

      case 'prop_berry_bush':
        _paintVolumeBerryBush(canvas, s);
        break;

      case 'prop_stone_boulder':
        _paintVolumeBoulder(canvas, s,
            shadow: const Color(0xFF343A40),
            mid: const Color(0xFF6C757D),
            highlight: const Color(0xFFCED4DA),
            mossy: true);
        break;

      case 'prop_iron_vein':
        _paintVolumeBoulder(canvas, s,
            shadow: const Color(0xFF23272E),
            mid: const Color(0xFF495057),
            highlight: const Color(0xFF868E96),
            mossy: false);
        _paintOreCrystals(canvas, s,
            core: const Color(0xFFD97736),
            shine: const Color(0xFFFFCA3A));
        break;

      case 'prop_gold_vein':
        _paintVolumeBoulder(canvas, s,
            shadow: const Color(0xFF23272E),
            mid: const Color(0xFF495057),
            highlight: const Color(0xFF868E96),
            mossy: false);
        _paintOreCrystals(canvas, s,
            core: const Color(0xFFF59E0B),
            shine: const Color(0xFFFFFBEB));
        break;

      case 'prop_treasure_chest_closed':
      case 'prop_treasure_chest_open':
      case 'build_storage_chest':
        _paintVolumeChest(
          canvas,
          s,
          isOpen: key == 'prop_treasure_chest_open',
          isRuneChest: key == 'build_storage_chest',
        );
        break;

      case 'prop_runic_monolith':
        _paintRunicMonolith(canvas, s);
        break;

      case 'prop_cave_entrance':
        _paintCaveEntrance(canvas, s);
        break;

      case 'prop_dungeon_ladder':
        _paintDungeonLadder(canvas, s);
        break;

      case 'build_campfire':
        _paintCampfire(canvas, s);
        break;

      case 'build_workbench':
        _paintWorkbench(canvas, s);
        break;

      case 'build_furnace':
        _paintFurnace(canvas, s);
        break;

      case 'build_wooden_wall':
        _paintWoodenWall(canvas, s);
        break;

      case 'build_stone_wall':
        _paintStoneWall(canvas, s);
        break;

      case 'build_wooden_door_closed':
      case 'build_wooden_door_open':
        _paintWoodenDoor(canvas, s, isOpen: key == 'build_wooden_door_open');
        break;

      case 'build_spike_trap':
        _paintSpikeTrap(canvas, s);
        break;

      case 'build_timber_cabin':
        _paintTimberCabin(canvas, s);
        break;

      case 'fx_aether_rift':
        _paintAetherRift(canvas, s, active: false);
        break;

      case 'fx_aether_rift_active':
        _paintAetherRift(canvas, s, active: true);
        break;

      case 'ui_joystick_base':
        _paintJoystickBase(canvas, s);
        break;

      case 'ui_joystick_knob':
        _paintJoystickKnob(canvas, s);
        break;

      default:
        fill.color = const Color(0xFF4CC9F0);
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.3, fill);
        canvas.drawCircle(Offset(s * 0.5, s * 0.5), s * 0.3, softStroke);
        break;
    }
  }

  void _paintAetherRift(Canvas canvas, double s, {required bool active}) {
    final Offset c = Offset(s * 0.5, s * 0.5);
    final Color coreColor =
        active ? const Color(0xFFFF4D6D) : const Color(0xFFD946EF);
    final Color rimColor =
        active ? const Color(0xFFFFB703) : const Color(0xFF38BDF8);

    canvas.drawCircle(
      c,
      s * 0.46,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          s * 0.46,
          [
            coreColor.withValues(alpha: 0.42),
            rimColor.withValues(alpha: 0.18),
            Colors.transparent,
          ],
          const [0.0, 0.62, 1.0],
        ),
    );

    canvas.drawCircle(
      c,
      s * 0.40,
      Paint()
        ..color = rimColor.withValues(alpha: 0.90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );

    for (int i = 0; i < 4; i++) {
      final double a = i * pi * 0.5;
      final Offset p = Offset(c.dx + cos(a) * 34, c.dy + sin(a) * 34);
      canvas.drawCircle(p, 5.5, Paint()..color = const Color(0xFFE0F2FE));
      canvas.drawCircle(p, 3.2, Paint()..color = rimColor);
    }

    final Rect voidOval = Rect.fromCenter(center: c, width: 34, height: 52);
    canvas.drawOval(
      voidOval.inflate(6),
      Paint()..color = coreColor.withValues(alpha: 0.60),
    );
    canvas.drawOval(voidOval, Paint()..color = const Color(0xFF070A12));
    canvas.drawOval(
      voidOval,
      Paint()
        ..color = const Color(0xFFF0ABFC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );
  }

  void _paintJoystickBase(Canvas canvas, double s) {
    final Offset c = Offset(s * 0.5, s * 0.5);
    canvas.drawCircle(
      c,
      s * 0.46,
      Paint()
        ..shader = ui.Gradient.radial(
          c,
          s * 0.46,
          [
            const Color(0xFF0A111E).withValues(alpha: 0.40),
            const Color(0xFF0A111E).withValues(alpha: 0.78),
          ],
          const [0.0, 1.0],
        ),
    );
    canvas.drawCircle(
      c,
      s * 0.45,
      Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );
    canvas.drawCircle(
      c,
      s * 0.28,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _paintJoystickKnob(Canvas canvas, double s) {
    final Offset c = Offset(s * 0.5, s * 0.5);
    canvas.drawCircle(
      c,
      s * 0.44,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(c.dx - s * 0.14, c.dy - s * 0.14),
          s * 0.55,
          const [
            Colors.white,
            Color(0xFFCBD5E1),
            Color(0xFF64748B),
          ],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawCircle(
      c,
      s * 0.44,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
  }

  void _paintVolumeOakTree(
    Canvas canvas,
    double s, {
    required Color trunkDark,
    required Color trunkLight,
    required Color deepLeaf,
    required Color midLeaf,
    required Color brightLeaf,
    required Color rimHighlight,
    bool hangingVines = false,
  }) {
    final double cx = s * 0.5;

    final Path trunk = Path()
      ..moveTo(cx - 22, s * 0.90)
      ..quadraticBezierTo(cx - 12, s * 0.78, cx - 11, s * 0.56)
      ..lineTo(cx + 11, s * 0.56)
      ..quadraticBezierTo(cx + 12, s * 0.78, cx + 22, s * 0.90)
      ..quadraticBezierTo(cx + 7, s * 0.87, cx, s * 0.92)
      ..quadraticBezierTo(cx - 7, s * 0.87, cx - 22, s * 0.90)
      ..close();

    canvas.drawPath(
      trunk,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 16, 0),
          Offset(cx + 18, 0),
          [trunkLight, trunkDark],
          const [0.0, 1.0],
        ),
    );
    canvas.drawPath(
      trunk,
      Paint()
        ..color = const Color(0xFF1F1108).withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final Paint barkGrain = Paint()
      ..color = trunkDark
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx - 4, s * 0.62), Offset(cx - 6, s * 0.86), barkGrain);
    canvas.drawLine(Offset(cx + 3, s * 0.64), Offset(cx + 5, s * 0.85), barkGrain);

    void drawLeafPuff(Offset center, double radius) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(center.dx - radius * 0.35, center.dy - radius * 0.35),
            radius * 1.35,
            [rimHighlight, brightLeaf, midLeaf, deepLeaf],
            const [0.0, 0.25, 0.68, 1.0],
          ),
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        0.15,
        pi * 0.85,
        false,
        Paint()
          ..color = deepLeaf.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }

    drawLeafPuff(Offset(cx - 24, s * 0.44), 22);
    drawLeafPuff(Offset(cx + 24, s * 0.44), 22);
    drawLeafPuff(Offset(cx, s * 0.25), 25);

    drawLeafPuff(Offset(cx - 28, s * 0.33), 20);
    drawLeafPuff(Offset(cx + 26, s * 0.32), 20);
    drawLeafPuff(Offset(cx - 14, s * 0.48), 21);
    drawLeafPuff(Offset(cx + 15, s * 0.47), 21);

    drawLeafPuff(Offset(cx - 11, s * 0.26), 22);
    drawLeafPuff(Offset(cx + 12, s * 0.28), 20);
    drawLeafPuff(Offset(cx, s * 0.37), 24);

    if (hangingVines) {
      final Paint vine = Paint()
        ..color = brightLeaf.withValues(alpha: 0.85)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (final double vx in const [-26.0, -14.0, 14.0, 26.0]) {
        canvas.drawLine(
          Offset(cx + vx, s * 0.50),
          Offset(cx + vx * 1.05, s * 0.72),
          vine,
        );
      }
    }
  }

  void _paintVolumePineTree(Canvas canvas, double s) {
    final double cx = s * 0.5;

    final Rect trunkRect = Rect.fromCenter(
        center: Offset(cx, s * 0.83), width: 18, height: 26);
    canvas.drawRRect(
      RRect.fromRectAndRadius(trunkRect, const Radius.circular(4)),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 9, 0),
          Offset(cx + 9, 0),
          const [Color(0xFF7F4F24), Color(0xFF3B2110)],
          const [0.0, 1.0],
        ),
    );

    for (int tier = 0; tier < 4; tier++) {
      final double topY = s * (0.50 - tier * 0.125);
      final double botY = topY + s * 0.26;
      final double halfW = s * (0.38 - tier * 0.065);

      final Path bough = Path()
        ..moveTo(cx, topY)
        ..lineTo(cx - halfW, botY)
        ..lineTo(cx - halfW * 0.55, botY - 6)
        ..lineTo(cx - halfW * 0.25, botY + 3)
        ..lineTo(cx, botY - 4)
        ..lineTo(cx + halfW * 0.25, botY + 3)
        ..lineTo(cx + halfW * 0.55, botY - 6)
        ..lineTo(cx + halfW, botY)
        ..close();

      canvas.drawPath(
        bough,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(cx - halfW, topY),
            Offset(cx + halfW, botY),
            const [Color(0xFF40916C), Color(0xFF1B4332), Color(0xFF0B251B)],
            const [0.0, 0.55, 1.0],
          ),
      );
      canvas.drawPath(
        bough,
        Paint()
          ..color = const Color(0xFF081C15).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );

      final Path snow = Path()
        ..moveTo(cx, topY)
        ..lineTo(cx - halfW * 0.58, topY + (botY - topY) * 0.48)
        ..quadraticBezierTo(cx - halfW * 0.25, topY + (botY - topY) * 0.36, cx,
            topY + (botY - topY) * 0.45)
        ..quadraticBezierTo(cx + halfW * 0.25, topY + (botY - topY) * 0.36,
            cx + halfW * 0.58, topY + (botY - topY) * 0.48)
        ..close();
      canvas.drawPath(
        snow,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(cx - 12, topY),
            Offset(cx + 12, topY + 20),
            const [Colors.white, Color(0xFFCAF0F8)],
            const [0.0, 1.0],
          ),
      );
    }
  }

  void _paintVolumePalmTree(Canvas canvas, double s) {
    final double cx = s * 0.5;

    final Path trunk = Path()
      ..moveTo(cx - 10, s * 0.90)
      ..quadraticBezierTo(cx - 15, s * 0.58, cx - 6, s * 0.34)
      ..lineTo(cx + 6, s * 0.34)
      ..quadraticBezierTo(cx - 2, s * 0.58, cx + 9, s * 0.90)
      ..close();
    canvas.drawPath(
      trunk,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 12, 0),
          Offset(cx + 10, 0),
          const [Color(0xFFB07D4F), Color(0xFF582F0E)],
          const [0.0, 1.0],
        ),
    );

    for (int i = 0; i < 7; i++) {
      final double angle = (i * pi * 2 / 7) - 0.2;
      canvas.save();
      canvas.translate(cx, s * 0.34);
      canvas.rotate(angle);
      final Path frond = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(s * 0.18, -14, s * 0.38, 3)
        ..quadraticBezierTo(s * 0.18, 10, 0, 0)
        ..close();
      canvas.drawPath(
        frond,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(s * 0.38, 0),
            i.isEven
                ? const [Color(0xFF74C69D), Color(0xFF2D6A4F)]
                : const [Color(0xFF52B788), Color(0xFF1B4332)],
            const [0.0, 1.0],
          ),
      );
      canvas.restore();
    }

    for (final Offset cPos in [
      Offset(cx - 5, s * 0.37),
      Offset(cx + 5, s * 0.37),
      Offset(cx, s * 0.41),
    ]) {
      canvas.drawCircle(
        cPos,
        5.5,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(cPos.dx - 2, cPos.dy - 2),
            7,
            const [Color(0xFF8D5B3C), Color(0xFF3B2110)],
            const [0.0, 1.0],
          ),
      );
    }
  }

  void _paintVolumeCactus(Canvas canvas, double s) {
    final double cx = s * 0.5;
    final Paint bodyPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(cx - 22, 0),
        Offset(cx + 22, 0),
        const [Color(0xFF74C69D), Color(0xFF2D6A4F), Color(0xFF1B4332)],
        const [0.0, 0.5, 1.0],
      );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, s * 0.56), width: 22, height: 64),
        const Radius.circular(11),
      ),
      bodyPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx - 17, s * 0.50), width: 18, height: 14),
        const Radius.circular(7),
      ),
      bodyPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx + 17, s * 0.44), width: 18, height: 14),
        const Radius.circular(7),
      ),
      bodyPaint,
    );

    canvas.drawCircle(
      Offset(cx, s * 0.28),
      6.5,
      Paint()..color = const Color(0xFFFF4D6D),
    );
    canvas.drawCircle(
      Offset(cx - 1.5, s * 0.27),
      2.5,
      Paint()..color = const Color(0xFFFFCCD5),
    );
  }

  void _paintVolumeBerryBush(Canvas canvas, double s) {
    final double cx = s * 0.5;
    final double cy = s * 0.52;

    void drawLeafCluster(Offset pos, double rad) {
      canvas.drawCircle(
        pos,
        rad,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(pos.dx - rad * 0.35, pos.dy - rad * 0.35),
            rad * 1.35,
            const [
              Color(0xFF80ED99),
              Color(0xFF40916C),
              Color(0xFF1B4332),
            ],
            const [0.0, 0.55, 1.0],
          ),
      );
    }

    drawLeafCluster(Offset(cx - 18, cy + 4), 22);
    drawLeafCluster(Offset(cx + 18, cy + 4), 22);
    drawLeafCluster(Offset(cx, cy - 12), 24);
    drawLeafCluster(Offset(cx, cy + 8), 23);

    for (final Offset b in [
      Offset(cx - 16, cy - 2),
      Offset(cx + 15, cy - 4),
      Offset(cx - 5, cy + 12),
      Offset(cx + 11, cy + 10),
      Offset(cx - 1, cy - 14),
      Offset(cx - 18, cy + 11),
    ]) {
      canvas.drawCircle(
        b,
        6.0,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(b.dx - 2, b.dy - 2),
            7.5,
            const [Color(0xFFFFCCD5), Color(0xFFE63946), Color(0xFF800F2F)],
            const [0.0, 0.45, 1.0],
          ),
      );
    }
  }

  void _paintVolumeBoulder(
    Canvas canvas,
    double s, {
    required Color shadow,
    required Color mid,
    required Color highlight,
    required bool mossy,
  }) {
    final double cx = s * 0.5;
    final double cy = s * 0.54;

    void drawStoneMass(Path path, Rect bounds) {
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(
            bounds.topLeft,
            bounds.bottomRight,
            [highlight, mid, shadow],
            const [0.0, 0.48, 1.0],
          ),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF161A1D).withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final Path mainRock = Path()
      ..moveTo(cx - 38, cy + 14)
      ..lineTo(cx - 30, cy - 18)
      ..lineTo(cx - 6, cy - 34)
      ..lineTo(cx + 26, cy - 22)
      ..lineTo(cx + 38, cy + 10)
      ..lineTo(cx + 18, cy + 30)
      ..lineTo(cx - 20, cy + 32)
      ..close();
    drawStoneMass(
        mainRock, Rect.fromCenter(center: Offset(cx, cy), width: 76, height: 66));

    final Path topFacet = Path()
      ..moveTo(cx - 30, cy - 18)
      ..lineTo(cx - 6, cy - 34)
      ..lineTo(cx + 14, cy - 12)
      ..lineTo(cx - 10, cy - 2)
      ..close();
    canvas.drawPath(
        topFacet, Paint()..color = highlight.withValues(alpha: 0.55));

    final Path sideRock = Path()
      ..moveTo(cx + 22, cy + 28)
      ..lineTo(cx + 30, cy + 14)
      ..lineTo(cx + 46, cy + 20)
      ..lineTo(cx + 40, cy + 34)
      ..close();
    drawStoneMass(sideRock, Rect.fromLTWH(cx + 22, cy + 14, 24, 20));

    if (mossy) {
      canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx - 6, cy - 24), width: 24, height: 9),
        Paint()..color = const Color(0xFF40916C).withValues(alpha: 0.75),
      );
    }
  }

  void _paintOreCrystals(
    Canvas canvas,
    double s, {
    required Color core,
    required Color shine,
  }) {
    final double cx = s * 0.5;
    final double cy = s * 0.54;

    for (final ({double dx, double dy, double angle, double sc}) c in const [
      (dx: -16, dy: -12, angle: -0.35, sc: 1.15),
      (dx: 14, dy: -10, angle: 0.42, sc: 1.05),
      (dx: -2, dy: 8, angle: 0.12, sc: 1.25),
    ]) {
      canvas.save();
      canvas.translate(cx + c.dx, cy + c.dy);
      canvas.rotate(c.angle);
      canvas.scale(c.sc, c.sc);

      final Path shard = Path()
        ..moveTo(0, -14)
        ..lineTo(9, -3)
        ..lineTo(6, 10)
        ..lineTo(-6, 10)
        ..lineTo(-9, -3)
        ..close();

      canvas.drawPath(
        shard,
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(-8, -14),
            const Offset(8, 10),
            [shine, core],
            const [0.0, 1.0],
          ),
      );
      canvas.drawPath(
        shard,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      canvas.restore();
    }
  }

  void _paintVolumeChest(Canvas canvas, double s,
      {required bool isOpen, required bool isRuneChest}) {
    final double cx = s * 0.5;
    final double cy = s * 0.55;
    final Rect bodyRect =
        Rect.fromCenter(center: Offset(cx, cy), width: 68, height: 48);

    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
      Paint()
        ..shader = ui.Gradient.linear(
          bodyRect.topCenter,
          bodyRect.bottomCenter,
          isRuneChest
              ? const [Color(0xFFA47148), Color(0xFF582F0E)]
              : const [Color(0xFF9C6644), Color(0xFF4A2C14)],
          const [0.0, 1.0],
        ),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(8)),
      Paint()
        ..color = const Color(0xFF1F1108)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final Color metal = isOpen
        ? const Color(0xFF6C757D)
        : (isRuneChest ? const Color(0xFF38BDF8) : const Color(0xFFFBBF24));

    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, cy - 2), width: 68, height: 8),
      Paint()..color = metal,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy - 2), width: 16, height: 18),
        const Radius.circular(4),
      ),
      Paint()..color = metal,
    );
  }

  void _paintRunicMonolith(Canvas canvas, double s) {
    final double cx = s * 0.5;
    final Path obelisk = Path()
      ..moveTo(cx - 22, s * 0.86)
      ..lineTo(cx - 16, s * 0.28)
      ..lineTo(cx, s * 0.14)
      ..lineTo(cx + 16, s * 0.28)
      ..lineTo(cx + 22, s * 0.86)
      ..close();

    canvas.drawPath(
      obelisk,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 20, 0),
          Offset(cx + 22, 0),
          const [Color(0xFFADB5BD), Color(0xFF495057)],
          const [0.0, 1.0],
        ),
    );
    canvas.drawCircle(
      Offset(cx, s * 0.48),
      18,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx, s * 0.48),
          18,
          [
            const Color(0xFF38BDF8),
            const Color(0xFF38BDF8).withValues(alpha: 0.0),
          ],
          const [0.0, 1.0],
        ),
    );
    canvas.drawCircle(
        Offset(cx, s * 0.48), 7, Paint()..color = const Color(0xFFE0F2FE));
  }

  void _paintCaveEntrance(Canvas canvas, double s) {
    final double cx = s * 0.5;
    final double cy = s * 0.55;
    final Path arch = Path()
      ..moveTo(cx - 44, cy + 26)
      ..lineTo(cx - 36, cy - 22)
      ..lineTo(cx - 10, cy - 38)
      ..lineTo(cx + 14, cy - 36)
      ..lineTo(cx + 38, cy - 18)
      ..lineTo(cx + 44, cy + 26)
      ..close();

    canvas.drawPath(
      arch,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(cx - 40, cy - 38),
          Offset(cx + 40, cy + 26),
          const [Color(0xFF8D99AE), Color(0xFF2B2D42)],
          const [0.0, 1.0],
        ),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 8), width: 48, height: 38),
      Paint()..color = const Color(0xFF07090F),
    );
    canvas.drawCircle(
      Offset(cx, cy + 8),
      11,
      Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.45),
    );
  }

  void _paintDungeonLadder(Canvas canvas, double s) {
    final double cx = s * 0.5;
    final Paint wood = Paint()..color = const Color(0xFFD4A373);
    canvas.drawRect(Rect.fromLTWH(cx - 16, 24, 6, 80), wood);
    canvas.drawRect(Rect.fromLTWH(cx + 10, 24, 6, 80), wood);
    for (double y = 34; y <= 94; y += 15) {
      canvas.drawRect(Rect.fromLTWH(cx - 16, y, 32, 5), wood);
    }
  }

  void _paintCampfire(Canvas canvas, double s) {
    final double cx = s * 0.5;
    final double cy = s * 0.58;
    for (int i = 0; i < 8; i++) {
      final double a = i * pi / 4;
      canvas.drawCircle(
        Offset(cx + cos(a) * 28, cy + sin(a) * 22),
        8,
        Paint()..color = const Color(0xFF6C757D),
      );
    }
    canvas.drawCircle(
      Offset(cx, cy - 6),
      20,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(cx, cy - 4),
          22,
          const [Color(0xFFFFF3B0), Color(0xFFF77F00), Color(0xFFD62828)],
          const [0.0, 0.55, 1.0],
        ),
    );
  }

  void _paintWorkbench(Canvas canvas, double s) {
    final double cx = s * 0.5;
    final double cy = s * 0.54;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: 76, height: 52),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF8B5A2B),
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, cy - 4), width: 66, height: 32),
      Paint()..color = const Color(0xFFBC8A5F),
    );
  }

  void _paintFurnace(Canvas canvas, double s) {
    final double cx = s * 0.5;
    final double cy = s * 0.54;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: 68, height: 68),
        const Radius.circular(14),
      ),
      Paint()..color = const Color(0xFF495057),
    );
    canvas.drawCircle(
      Offset(cx, cy + 12),
      13,
      Paint()..color = const Color(0xFFFF6B35),
    );
  }

  void _paintWoodenWall(Canvas canvas, double s) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 16, 96, 96),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFF7F4F24),
    );
  }

  void _paintStoneWall(Canvas canvas, double s) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(16, 16, 96, 96),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF5C677D),
    );
  }

  void _paintWoodenDoor(Canvas canvas, double s, {required bool isOpen}) {
    if (isOpen) {
      canvas.drawRect(
        const Rect.fromLTWH(18, 22, 18, 84),
        Paint()..color = const Color(0xFF9C6644),
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(18, 42, 92, 42),
          const Radius.circular(8),
        ),
        Paint()..color = const Color(0xFF8B5A2B),
      );
    }
  }

  void _paintSpikeTrap(Canvas canvas, double s) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(22, 22, 84, 84),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF5C4033),
    );
    for (double y = 40; y <= 88; y += 24) {
      for (double x = 40; x <= 88; x += 24) {
        canvas.drawCircle(
            Offset(x, y), 6, Paint()..color = const Color(0xFFE2E8F0));
      }
    }
  }

  void _paintTimberCabin(Canvas canvas, double s) {
    final double cx = s * 0.5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(18, 52, 92, 62),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF7F4F24),
    );
    final Path roof = Path()
      ..moveTo(cx, 12)
      ..lineTo(10, 56)
      ..lineTo(118, 56)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF9B2226));
    canvas.drawRect(
      const Rect.fromLTWH(54, 78, 20, 36),
      Paint()..color = const Color(0xFF4A2C14),
    );
    canvas.drawRect(
      const Rect.fromLTWH(28, 70, 16, 16),
      Paint()..color = const Color(0xFFFFD166),
    );
    canvas.drawRect(
      const Rect.fromLTWH(84, 70, 16, 16),
      Paint()..color = const Color(0xFFFFD166),
    );
  }
}