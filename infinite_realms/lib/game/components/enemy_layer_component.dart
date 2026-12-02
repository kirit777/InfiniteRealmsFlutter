import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../assets/game_sprite_bank.dart';
import '../../models/enemy_model.dart';
import '../infinite_realms_game.dart';

class EnemyLayerComponent extends Component
    with HasGameReference<InfiniteRealmsGame> {
  final List<EnemyEntity> enemies;
  double _animTime = 0.0;

  final Paint _shadowPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.36)
    ..style = PaintingStyle.fill;
  final Paint _spritePaint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _hitFlashPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..colorFilter = const ColorFilter.mode(Colors.white, BlendMode.srcATop);
  final Paint _hpBgPaint = Paint()
    ..color = Colors.black.withValues(alpha: 0.78);
  final Paint _hpFillPaint = Paint()..color = const Color(0xFFEF4444);
  final Paint _bossHpFillPaint = Paint()..color = const Color(0xFFF59E0B);

  EnemyLayerComponent(this.enemies) : super(priority: 12);

  @override
  void update(double dt) {
    super.update(dt);
    _animTime += dt;
  }

  String _spriteKeyForEnemy(EnemyEntity enemy) {
    if (enemy.id.startsWith('riftfoe_')) {
      return 'enemy_aether_stalker';
    }
    final String tag = enemy.species.name.toLowerCase();
    if (enemy.isBoss) {
      if (tag.contains('treant')) return 'boss_ancient_treant';
      if (tag.contains('wyrm') || tag.contains('sand')) return 'boss_sand_wyrm';
      if (tag.contains('yeti') || tag.contains('frost')) return 'boss_frost_yeti';
      return 'boss_magma_warden';
    }
    if (tag.contains('boar')) return 'enemy_wild_boar';
    if (tag.contains('wolf')) return 'enemy_timber_wolf';
    if (tag.contains('scorpion')) return 'enemy_dune_scorpion';
    if (tag.contains('raider') || tag.contains('sand')) {
      return 'enemy_sand_raider';
    }
    if (tag.contains('bogling') || tag.contains('mire')) {
      return 'enemy_mire_bogling';
    }
    if (tag.contains('troll') || tag.contains('frost')) {
      return 'enemy_frost_troll';
    }
    return 'enemy_forest_bandit';
  }

  @override
  void render(Canvas canvas) {
    final Rect visibleRect = game.camera.visibleWorldRect.inflate(90.0);
    final double playerX = game.playerState.position.x;

    for (final EnemyEntity enemy in enemies) {
      if (!enemy.isAlive) continue;
      if (!visibleRect.contains(Offset(enemy.position.x, enemy.position.y))) {
        continue;
      }

      final double x = enemy.position.x;
      final double y = enemy.position.y;
      final double r = enemy.radius;
      final double phase = enemy.id.hashCode * 0.01;
      final double bob = sin(_animTime * 6.5 + phase) * 1.4;
      final double tilt = sin(_animTime * 6.5 + phase) * 0.04;
      final bool faceLeft = enemy.aiState == EnemyAiState.chase
          ? (playerX < x)
          : (enemy.id.hashCode.isOdd);

      // Ground Contact Shadow
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, y + r * 0.72),
          width: r * 2.0,
          height: r * 0.85,
        ),
        _shadowPaint,
      );

      final ui.Image? sprite =
          GameSpriteBank.instance.getSprite(_spriteKeyForEnemy(enemy));
      if (sprite != null) {
        final double drawSize = enemy.isBoss ? r * 2.75 : r * 2.55;
        final Rect src = Rect.fromLTWH(
          0,
          0,
          sprite.width.toDouble(),
          sprite.height.toDouble(),
        );
        final Rect dst = Rect.fromCenter(
          center: Offset.zero,
          width: drawSize,
          height: drawSize,
        );

        canvas.save();
        canvas.translate(x, y + bob);
        canvas.rotate(tilt);
        if (faceLeft) {
          canvas.scale(-1.0, 1.0);
        }
        canvas.drawImageRect(
          sprite,
          src,
          dst,
          enemy.hitFlashTimer > 0 ? _hitFlashPaint : _spritePaint,
        );
        canvas.restore();
      }

      // Health Bar above damaged enemies or bosses
      if (enemy.isBoss || enemy.health < enemy.maxHealth) {
        final double barW = enemy.isBoss ? 52.0 : 32.0;
        final double barH = enemy.isBoss ? 5.5 : 4.2;
        final double ratio =
            (enemy.health / enemy.maxHealth).clamp(0.0, 1.0);
        final Rect bgRect = Rect.fromCenter(
          center: Offset(x, y - r - 12),
          width: barW,
          height: barH,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(bgRect, const Radius.circular(2.5)),
          _hpBgPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bgRect.left, bgRect.top, barW * ratio, barH),
            const Radius.circular(2.5),
          ),
          enemy.isBoss ? _bossHpFillPaint : _hpFillPaint,
        );
      }
    }
  }
}