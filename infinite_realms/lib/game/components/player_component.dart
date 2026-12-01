import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart';
import '../../core/config/game_config.dart';
import '../../models/biome_type.dart';
import '../../models/item_model.dart';
import '../../models/player_state.dart';
import '../../systems/inventory_manager.dart';
import '../../world/chunk_manager.dart';

class PlayerComponent extends PositionComponent {
  final PlayerState state;
  final ChunkManager chunkManager;
  final InventoryManager inventory;
  final VoidCallback? onSwingHitCheck;
  final VoidCallback? onDodgeTriggered;

  Vector2 moveInput = Vector2.zero();
  bool sprintInput = false;

  double _walkCycle = 0.0;
  double _idleBreath = 0.0;
  double _footstepTimer = 0.0;
  final Random _rng = Random();

  PlayerComponent({
    required this.state,
    required this.chunkManager,
    required this.inventory,
    this.onSwingHitCheck,
    this.onDodgeTriggered,
  }) : super(
          position: state.position.clone(),
          size: Vector2.all(56),
          anchor: Anchor.center,
          priority: 10,
        );

  void triggerDodge() {
    if (!state.canDodge || !state.isAlive) return;
    state.isDodging = true;
    state.dodgeTimer = GameConfig.dodgeDuration;
    state.dodgeCooldownTimer = GameConfig.dodgeCooldown;
    state.stamina = (state.stamina - GameConfig.dodgeStaminaCost)
        .clamp(0.0, state.maxStamina);

    if (moveInput.length2 > 0.01) {
      state.dodgeDirection = moveInput.normalized();
    } else {
      state.dodgeDirection =
          Vector2(cos(state.facingAngle), sin(state.facingAngle));
    }
    state.facingAngle = atan2(state.dodgeDirection.y, state.dodgeDirection.x);
    _spawnDustBurst(count: 10, color: const Color(0xFFE0E1DD));
    onDodgeTriggered?.call();
  }

  void triggerAttack() {
    if (state.isAttacking || !state.isAlive) return;
    state.isAttacking = true;
    state.attackAnimTimer = 0.24;
    onSwingHitCheck?.call();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!state.isAlive) return;

    _idleBreath += dt * 3.2;

    if (state.dodgeCooldownTimer > 0) {
      state.dodgeCooldownTimer = max(0.0, state.dodgeCooldownTimer - dt);
    }
    if (state.invulnerabilityTimer > 0) {
      state.invulnerabilityTimer = max(0.0, state.invulnerabilityTimer - dt);
    }
    if (state.hitFlashTimer > 0) {
      state.hitFlashTimer = max(0.0, state.hitFlashTimer - dt);
    }
    if (state.comboResetTimer > 0) {
      state.comboResetTimer = max(0.0, state.comboResetTimer - dt);
      if (state.comboResetTimer <= 0) {
        state.comboCount = 0;
      }
    }
    if (state.shockwaveTimer > 0) {
      state.shockwaveTimer = max(0.0, state.shockwaveTimer - dt);
    }
    if (state.isAttacking) {
      state.attackAnimTimer -= dt;
      if (state.attackAnimTimer <= 0) {
        state.isAttacking = false;
      }
    }

    state.hunger = max(0.0, state.hunger - GameConfig.hungerDrainPerSec * dt);
    state.thirst = max(0.0, state.thirst - GameConfig.thirstDrainPerSec * dt);
    if (state.hunger <= 0 || state.thirst <= 0) {
      state.health = max(0.0, state.health - 1.5 * dt);
    }

    final BiomeType currentBiome =
        chunkManager.getBiomeAtWorldPos(state.position);
    final double biomeSpeedMod =
        currentBiome.movementMultiplier * inventory.speedMultiplier;

    Vector2 desiredVelocity = Vector2.zero();

    if (state.isDodging) {
      state.dodgeTimer -= dt;
      desiredVelocity = state.dodgeDirection * GameConfig.dodgeSpeed;
      if (state.dodgeTimer <= 0) {
        state.isDodging = false;
      }
    } else if (moveInput.length2 > 0.005) {
      final Vector2 dir =
          moveInput.length > 1.0 ? moveInput.normalized() : moveInput;
      state.facingAngle = atan2(dir.y, dir.x);

      final bool canSprint = sprintInput && state.stamina > 2.0;
      state.isSprinting = canSprint;

      final double speed = GameConfig.walkSpeed *
          biomeSpeedMod *
          (canSprint ? GameConfig.sprintMultiplier : 1.0);
      desiredVelocity = dir * speed;

      if (canSprint) {
        state.stamina =
            max(0.0, state.stamina - GameConfig.staminaDrainPerSec * dt);
      } else {
        state.stamina = min(
            state.maxStamina, state.stamina + GameConfig.staminaRegenPerSec * dt);
      }

      _walkCycle += dt * (canSprint ? 13.5 : 9.0);
      _footstepTimer += dt * (canSprint ? 1.6 : 1.0);
      if (_footstepTimer >= 0.34) {
        _footstepTimer = 0.0;
        _spawnFootstepParticle(currentBiome);
      }
    } else {
      state.isSprinting = false;
      state.stamina = min(
          state.maxStamina, state.stamina + GameConfig.staminaRegenPerSec * dt);
      _walkCycle = 0.0;
    }

    state.velocity = desiredVelocity;

    if (desiredVelocity.length2 > 0.001) {
      final Vector2 stepX =
          Vector2(state.position.x + desiredVelocity.x * dt, state.position.y);
      if (chunkManager.canMoveTo(stepX, GameConfig.playerRadius)) {
        state.position.x = stepX.x;
      }

      final Vector2 stepY =
          Vector2(state.position.x, state.position.y + desiredVelocity.y * dt);
      if (chunkManager.canMoveTo(stepY, GameConfig.playerRadius)) {
        state.position.y = stepY.y;
      }
    }

    position.setFrom(state.position);
  }

  void _spawnFootstepParticle(BiomeType biome) {
    final Color pColor =
        (biome == BiomeType.shallowWater || biome == BiomeType.swamp)
            ? const Color(0xFF90E0EF).withValues(alpha: 0.7)
            : (biome == BiomeType.snowyMountains
                ? Colors.white.withValues(alpha: 0.75)
                : const Color(0xFFD4C5A9).withValues(alpha: 0.55));

    parent?.add(
      ParticleSystemComponent(
        position: state.position + Vector2(0, 14),
        particle: AcceleratedParticle(
          lifespan: 0.35,
          speed: Vector2(
              (_rng.nextDouble() - 0.5) * 24, (_rng.nextDouble() - 0.5) * 24),
          child: CircleParticle(
            radius: 2.6,
            paint: Paint()..color = pColor,
          ),
        ),
      ),
    );
  }

  void _spawnDustBurst({required int count, required Color color}) {
    parent?.add(
      ParticleSystemComponent(
        position: state.position + Vector2(0, 10),
        particle: Particle.generate(
          count: count,
          lifespan: 0.4,
          generator: (i) {
            final double angle = (i / count) * pi * 2;
            return AcceleratedParticle(
              speed: Vector2(cos(angle), sin(angle)) *
                  (45 + _rng.nextDouble() * 35),
              child: CircleParticle(
                radius: 3.0,
                paint: Paint()..color = color.withValues(alpha: 0.7),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void render(Canvas canvas) {
    final double cx = size.x * 0.5;
    final double cy = size.y * 0.5;

    // Expanding 3-Hit Aether Nova Shockwave Ring
    if (state.shockwaveTimer > 0) {
      final double progress =
          (1.0 - state.shockwaveTimer / 0.35).clamp(0.0, 1.0);
      final double waveRadius = 24.0 + progress * 95.0;
      final double alpha = (1.0 - progress).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(cx, cy),
        waveRadius,
        Paint()
          ..color = const Color(0xFF4CC9F0).withValues(alpha: alpha * 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0 * (1.0 - progress * 0.6),
      );
      canvas.drawCircle(
        Offset(cx, cy),
        waveRadius * 0.85,
        Paint()
          ..color = const Color(0xFFC77DFF).withValues(alpha: alpha * 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    final Paint fill = Paint()..style = PaintingStyle.fill;
    final Paint outline = Paint()
      ..color = const Color(0xFF0D1117)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // 1. Soft Layered Ground Contact Shadow
    fill.color = Colors.black.withValues(alpha: 0.34);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 16), width: 28, height: 11),
      fill,
    );

    final bool isMoving = _walkCycle > 0.001;
    final double bob = isMoving ? sin(_walkCycle) * 2.2 : sin(_idleBreath) * 0.9;
    final double legSwing = isMoving ? sin(_walkCycle) * 5.0 : 0.0;

    canvas.save();
    canvas.translate(cx, cy + bob);

    if (state.isDodging) {
      canvas.rotate((1.0 - state.dodgeTimer / GameConfig.dodgeDuration) * pi * 2);
    }

    final bool hurtFlashed = state.hitFlashTimer > 0;
    final String? armorId = inventory.equipped[EquipSlotType.armor]?.itemId;

    // 2. Flowing Adventurer Cape (behind body)
    final double capeSway = sin(_idleBreath + _walkCycle * 0.5) * 2.5;
    final Path cape = Path()
      ..moveTo(-9, -3)
      ..lineTo(9, -3)
      ..lineTo(11 + capeSway, 13)
      ..lineTo(-11 + capeSway, 13)
      ..close();
    fill.color = hurtFlashed
        ? const Color(0xFFFF8FA3)
        : (armorId == 'iron_chestplate'
            ? const Color(0xFF9B2226)
            : const Color(0xFF1B4332));
    canvas.drawPath(cape, fill);
    canvas.drawPath(cape, outline);

    // 3. Articulated Boots with Sole Trim
    for (final int side in [-1, 1]) {
      final double bx = side * 5.2;
      final double by = 11.5 + side * legSwing;
      final RRect bootRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(bx, by), width: 7.5, height: 8.5),
        const Radius.circular(3.5),
      );
      fill.color = hurtFlashed ? Colors.white : const Color(0xFF3D2516);
      canvas.drawRRect(bootRect, fill);
      canvas.drawRRect(bootRect, outline);
    }

    // 4. Layered Torso Tunic / Cuirass + Shoulder Pauldrons
    final RRect torsoRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, 2), width: 21, height: 19),
      const Radius.circular(6),
    );
    fill.color = hurtFlashed
        ? const Color(0xFFFF6B6B)
        : (armorId == 'iron_chestplate'
            ? const Color(0xFF90A4AE)
            : (armorId == 'leather_tunic'
                ? const Color(0xFF9C6644)
                : const Color(0xFF1E56A0)));
    canvas.drawRRect(torsoRect, fill);

    // Chest armor highlight / trim
    fill.color = armorId == 'iron_chestplate'
        ? const Color(0xFFCFD8DC)
        : Colors.white.withValues(alpha: 0.16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -1), width: 13, height: 8),
        const Radius.circular(3),
      ),
      fill,
    );
    canvas.drawRRect(torsoRect, outline);

    // Shoulder Pauldrons
    for (final int side in [-1, 1]) {
      final Offset pCenter = Offset(side * 10.5, -2.5);
      fill.color = armorId == 'iron_chestplate'
          ? const Color(0xFFB0BEC5)
          : const Color(0xFF7F4F24);
      canvas.drawCircle(pCenter, 4.6, fill);
      canvas.drawCircle(pCenter, 4.6, outline);
    }

    // Leather Belt & Gold Buckle
    fill.color = const Color(0xFF4A2C18);
    canvas.drawRect(
        Rect.fromCenter(center: const Offset(0, 6.5), width: 20, height: 3.8),
        fill);
    fill.color = const Color(0xFFF4C96B);
    canvas.drawRect(
        Rect.fromCenter(center: const Offset(0, 6.5), width: 4.5, height: 4.2),
        fill);

    // 5. Expressive Hero Head, Stylized Hair & Scarf Collar
    fill.color = const Color(0xFFE09F3E);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, -4.5), width: 16, height: 4.5),
        const Radius.circular(2.2),
      ),
      fill,
    );

    const Offset headCenter = Offset(0, -11.5);
    fill.color = hurtFlashed ? Colors.white : const Color(0xFFF6C69B);
    canvas.drawCircle(headCenter, 9.0, fill);
    canvas.drawCircle(headCenter, 9.0, outline);

    // Sculpted Hair with Front Fringe & Highlight
    final Path hair = Path()
      ..moveTo(-9.2, -11.0)
      ..quadraticBezierTo(-9.5, -21.5, 0, -21.2)
      ..quadraticBezierTo(9.5, -21.5, 9.2, -11.0)
      ..lineTo(5.5, -14.5)
      ..lineTo(1.5, -12.2)
      ..lineTo(-2.5, -14.8)
      ..lineTo(-6.0, -12.5)
      ..close();
    fill.color = const Color(0xFF232738);
    canvas.drawPath(hair, fill);
    canvas.drawPath(hair, outline);

    // Hair Rim Highlight
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(0, -14), width: 13, height: 9),
      pi * 1.15,
      pi * 0.7,
      false,
      Paint()
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Directional Eyes with Catchlights
    final double lookX = cos(state.facingAngle) * 3.2;
    final double lookY = sin(state.facingAngle) * 2.0;
    for (final int side in [-1, 1]) {
      final Offset eyePos = Offset(lookX + side * 2.7, -10.8 + lookY);
      fill.color = const Color(0xFF111827);
      canvas.drawOval(
        Rect.fromCenter(center: eyePos, width: 2.6, height: 3.4),
        fill,
      );
      fill.color = Colors.white;
      canvas.drawCircle(Offset(eyePos.dx - 0.5, eyePos.dy - 0.8), 0.75, fill);
    }

    // 6. Equipped Weapon / Tool / Bow with Metallic Edge & Slash Trail
    final ItemDefinition? mainHand = inventory.equippedMainHandDef;
    if (mainHand != null) {
      canvas.save();
      double weaponAngle = state.facingAngle;
      if (state.isAttacking && !mainHand.id.contains('bow')) {
        final double progress = 1.0 - (state.attackAnimTimer / 0.24);
        weaponAngle += -1.15 + progress * 2.3;

        final Paint slashGlow = Paint()
          ..color = mainHand.iconColor.withValues(alpha: 0.48 * (1.0 - progress))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9.0
          ..strokeCap = StrokeCap.round;
        final Paint slashCore = Paint()
          ..color = Colors.white.withValues(alpha: 0.85 * (1.0 - progress))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round;
        final Rect arcRect = Rect.fromCircle(center: Offset.zero, radius: 30);
        canvas.drawArc(arcRect, state.facingAngle - 1.15, progress * 2.3, false,
            slashGlow);
        canvas.drawArc(arcRect, state.facingAngle - 1.15, progress * 2.3, false,
            slashCore);
      }
      canvas.rotate(weaponAngle);

      // Gauntlet Hand Grip
      fill.color = const Color(0xFF7F4F24);
      canvas.drawCircle(const Offset(11, 0), 3.4, fill);
      canvas.drawCircle(const Offset(11, 0), 3.4, outline);

      if (mainHand.id.contains('bow')) {
        final Paint bowPaint = Paint()
          ..color = mainHand.iconColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(13, 0), width: 13, height: 26),
          -pi * 0.45,
          pi * 0.9,
          false,
          bowPaint,
        );
        canvas.drawLine(
          const Offset(13, -12),
          const Offset(13, 12),
          Paint()
            ..color = Colors.white70
            ..strokeWidth = 1.1,
        );
      } else {
        fill.color = const Color(0xFF6F4518);
        canvas.drawRect(const Rect.fromLTWH(9, -1.8, 12, 3.6), fill);

        fill.color = mainHand.iconColor;
        if (mainHand.id.contains('axe')) {
          final Path axeHead = Path()
            ..moveTo(18, -2)
            ..lineTo(25, -8)
            ..quadraticBezierTo(28, -2, 25, 4)
            ..lineTo(18, 2)
            ..close();
          canvas.drawPath(axeHead, fill);
          canvas.drawPath(axeHead, outline);
        } else if (mainHand.id.contains('pickaxe')) {
          final Path pickHead = Path()
            ..moveTo(19, -9)
            ..quadraticBezierTo(24, 0, 19, 9)
            ..lineTo(22, 9)
            ..quadraticBezierTo(27, 0, 22, -9)
            ..close();
          canvas.drawPath(pickHead, fill);
          canvas.drawPath(pickHead, outline);
        } else if (mainHand.id == 'fishing_rod') {
          canvas.drawRect(const Rect.fromLTWH(16, -1.2, 20, 2.4), fill);
        } else {
          fill.color = const Color(0xFFF4C96B);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(15, -5.5, 3.2, 11),
              const Radius.circular(1.5),
            ),
            fill,
          );
          final Path blade = Path()
            ..moveTo(18, -3.0)
            ..lineTo(32, -2.2)
            ..lineTo(36, 0)
            ..lineTo(32, 2.2)
            ..lineTo(18, 3.0)
            ..close();
          fill.color = mainHand.iconColor;
          canvas.drawPath(blade, fill);
          canvas.drawPath(blade, outline);
          canvas.drawLine(
            const Offset(19, 0),
            const Offset(31, 0),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.7)
              ..strokeWidth = 1.1,
          );
        }
      }
      canvas.restore();
    }

    canvas.restore();
  }
}