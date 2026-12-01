import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../core/config/game_config.dart';
import '../models/biome_type.dart';
import '../models/enemy_model.dart';
import '../models/player_state.dart';
import '../models/projectile.dart';
import '../world/chunk_manager.dart';
import '../world/environment_controller.dart';
import '../models/world_prop.dart';

class EnemyAiSystem {
  final List<EnemyEntity> enemies = [];
  final Random _rng;
  double _spawnCheckTimer = 0.0;
  int _spawnCounter = 0;

  static const int maxActiveEnemies = 16;
  static const double despawnDistance = 1450.0;

  EnemyAiSystem(int seed) : _rng = Random(seed ^ 0xE11E);

  void clear() {
    enemies.clear();
  }

  void update({
    required double dt,
    required PlayerState player,
    required ChunkManager chunkManager,
    required EnvironmentController environment,
    required void Function(double rawDamage, Vector2 knockbackDir, String attackerName)
        onPlayerHit,
    required void Function(ProjectileEntity proj) onSpawnProjectile,
    required void Function(String bossName) onBossEncountered,
  }) {
    // 1. Periodic Biome- & Progression-Aware Spawning (disabled inside fixed-roster dungeons)
    if (!chunkManager.isInDungeon) {
      _spawnCheckTimer += dt;
      if (_spawnCheckTimer >= 2.2) {
        _spawnCheckTimer = 0.0;
        if (enemies.length < maxActiveEnemies && player.isAlive) {
          _trySpawnNearPlayer(
            player: player,
            chunkManager: chunkManager,
            environment: environment,
            onBossEncountered: onBossEncountered,
          );
        }
      }
    }

    // 2. Simulate Active Enemies & Cull Far Entities
    for (int i = enemies.length - 1; i >= 0; i--) {
      final EnemyEntity enemy = enemies[i];
      if (!enemy.isAlive) {
        enemies.removeAt(i);
        continue;
      }

      final double distToPlayer = enemy.position.distanceTo(player.position);
      if (!chunkManager.isInDungeon && distToPlayer > despawnDistance) {
        enemies.removeAt(i);
        continue;
      }

      if (enemy.attackCooldown > 0) {
        enemy.attackCooldown = max(0.0, enemy.attackCooldown - dt);
      }
      if (enemy.dodgeCooldown > 0) {
        enemy.dodgeCooldown = max(0.0, enemy.dodgeCooldown - dt);
      }
      if (enemy.hitFlashTimer > 0) {
        enemy.hitFlashTimer = max(0.0, enemy.hitFlashTimer - dt);
      }

      // Check player-built Spike Traps
      final WorldProp? trap = chunkManager.findNearestProp(enemy.position, 24.0);
      if (trap != null &&
          trap.type == WorldPropType.spikeTrap &&
          trap.trapCooldown <= 0) {
        trap.trapCooldown = 0.85;
        enemy.health -= 14.0;
        enemy.hitFlashTimer = 0.14;
      }

      _updateSingleEnemyAi(
        dt: dt,
        enemy: enemy,
        player: player,
        distToPlayer: distToPlayer,
        chunkManager: chunkManager,
        environment: environment,
        onPlayerHit: onPlayerHit,
        onSpawnProjectile: onSpawnProjectile,
      );
    }
  }

  void _updateSingleEnemyAi({
    required double dt,
    required EnemyEntity enemy,
    required PlayerState player,
    required double distToPlayer,
    required ChunkManager chunkManager,
    required EnvironmentController environment,
    required void Function(double rawDamage, Vector2 knockbackDir, String attackerName)
        onPlayerHit,
    required void Function(ProjectileEntity proj) onSpawnProjectile,
  }) {
    // Effective detection range scales with player sprinting noise and night/fog visibility
    final double noiseBonus = player.isSprinting ? 75.0 : 0.0;
    final double weatherPenalty =
        environment.currentWeather == WeatherType.fog ? 0.72 : 1.0;
    final double effectiveDetectRange =
        (max(enemy.visionRange, enemy.hearingRange + noiseBonus)) * weatherPenalty;

    final bool canDetectPlayer = player.isAlive &&
        (enemy.aiState == EnemyAiState.sleep
            ? distToPlayer < 46.0
            : distToPlayer <= effectiveDetectRange);

    // Nighttime sleep behavior for diurnal beasts
    if (enemy.nocturnalSleeper &&
        environment.isNight &&
        !canDetectPlayer &&
        enemy.aiState != EnemyAiState.returnHome &&
        enemy.aiState != EnemyAiState.sleep) {
      enemy.aiState = EnemyAiState.sleep;
      enemy.velocity.setZero();
      return;
    }
    if (enemy.aiState == EnemyAiState.sleep) {
      if (!environment.isNight || canDetectPlayer) {
        enemy.aiState = canDetectPlayer ? EnemyAiState.chase : EnemyAiState.idle;
        enemy.stateTimer = 1.0;
      } else {
        return;
      }
    }

    // Low-HP retreat check for non-boss enemies
    if (!enemy.isBoss &&
        enemy.personality != EnemyPersonality.aggressivePack &&
        enemy.health < enemy.maxHealth * 0.25 &&
        distToPlayer < 260.0) {
      enemy.aiState = EnemyAiState.retreat;
    }

    // Agile dodge reaction if player swings nearby
    if (player.isAttacking &&
        distToPlayer < 88.0 &&
        enemy.dodgeCooldown <= 0 &&
        (enemy.species == EnemySpecies.forestBandit ||
            enemy.species == EnemySpecies.sandRaider ||
            enemy.species == EnemySpecies.timberWolf)) {
      enemy.aiState = EnemyAiState.dodge;
      enemy.stateTimer = 0.26;
      enemy.dodgeCooldown = 3.2;
      final Vector2 away = (enemy.position - player.position).normalized();
      final Vector2 perpendicular = Vector2(-away.y, away.x) *
          (_rng.nextBool() ? 1.0 : -1.0);
      enemy.velocity = (away * 0.4 + perpendicular * 0.9).normalized() *
          (enemy.moveSpeed * 2.1);
    }

    switch (enemy.aiState) {
      case EnemyAiState.idle:
        enemy.velocity.setZero();
        if (canDetectPlayer) {
          enemy.aiState = EnemyAiState.chase;
          enemy.lastKnownPlayerPos = player.position.clone();
          break;
        }
        enemy.stateTimer -= dt;
        if (enemy.stateTimer <= 0) {
          enemy.aiState = enemy.patrolWaypoints.isNotEmpty
              ? EnemyAiState.patrol
              : EnemyAiState.wander;
          enemy.stateTimer = 2.5 + _rng.nextDouble() * 2.5;
          final double a = _rng.nextDouble() * pi * 2;
          enemy.velocity = Vector2(cos(a), sin(a)) * (enemy.moveSpeed * 0.45);
        }
        break;

      case EnemyAiState.wander:
        if (canDetectPlayer) {
          enemy.aiState = EnemyAiState.chase;
          enemy.lastKnownPlayerPos = player.position.clone();
          break;
        }
        enemy.stateTimer -= dt;
        if (enemy.position.distanceTo(enemy.homePosition) > 220.0) {
          final Vector2 back = (enemy.homePosition - enemy.position).normalized();
          enemy.velocity = back * (enemy.moveSpeed * 0.5);
        }
        if (enemy.stateTimer <= 0) {
          enemy.aiState = EnemyAiState.idle;
          enemy.stateTimer = 1.2 + _rng.nextDouble() * 1.8;
        }
        break;

      case EnemyAiState.patrol:
        if (canDetectPlayer) {
          enemy.aiState = EnemyAiState.chase;
          enemy.lastKnownPlayerPos = player.position.clone();
          break;
        }
        if (enemy.patrolWaypoints.isEmpty) {
          enemy.aiState = EnemyAiState.wander;
          break;
        }
        final Vector2 wp = enemy.patrolWaypoints[enemy.currentWaypointIndex];
        final Vector2 toWp = wp - enemy.position;
        if (toWp.length < 18.0) {
          enemy.currentWaypointIndex =
              (enemy.currentWaypointIndex + 1) % enemy.patrolWaypoints.length;
          enemy.aiState = EnemyAiState.idle;
          enemy.stateTimer = 1.0;
        } else {
          enemy.velocity = toWp.normalized() * (enemy.moveSpeed * 0.55);
        }
        break;

      case EnemyAiState.chase:
        if (canDetectPlayer) {
          enemy.lastKnownPlayerPos = player.position.clone();
        } else if (distToPlayer > effectiveDetectRange * 1.35) {
          enemy.aiState = EnemyAiState.search;
          enemy.stateTimer = 3.2;
          break;
        }

        if (distToPlayer <= enemy.attackRange) {
          enemy.aiState = EnemyAiState.attack;
          enemy.velocity.setZero();
          break;
        }

        final Vector2 toPlayer = (player.position - enemy.position).normalized();
        enemy.velocity = toPlayer * enemy.moveSpeed;
        break;

      case EnemyAiState.attack:
        enemy.velocity.setZero();
        final Vector2 toPlayer = player.position - enemy.position;
        if (toPlayer.length > 0.01) {
          enemy.facingAngle = atan2(toPlayer.y, toPlayer.x);
        }

        if (distToPlayer > enemy.attackRange * 1.22) {
          enemy.aiState = EnemyAiState.chase;
          break;
        }

        if (enemy.attackCooldown <= 0 && player.isAlive) {
          enemy.attackCooldown = enemy.isBoss ? 1.15 : 1.35;
          final Vector2 dir = toPlayer.length > 0.01
              ? toPlayer.normalized()
              : Vector2(cos(enemy.facingAngle), sin(enemy.facingAngle));

          if (enemy.isRanged) {
            onSpawnProjectile(
              ProjectileEntity(
                id: 'eproj_${DateTime.now().microsecondsSinceEpoch}',
                fromPlayer: false,
                position: enemy.position + dir * (enemy.radius + 6),
                velocity: dir * 310.0,
                damage: enemy.attackDamage,
                critChance: 0.08,
                color: enemy.accentColor,
                radius: enemy.isBoss ? 7.5 : 5.0,
                isArrow: false,
                lifeRemaining: 1.5,
              ),
            );
          } else {
            // Melee lunge impulse & hit
            enemy.velocity = dir * 180.0;
            onPlayerHit(enemy.attackDamage, dir, enemy.name);
          }
        }
        break;

      case EnemyAiState.dodge:
        enemy.stateTimer -= dt;
        if (enemy.stateTimer <= 0) {
          enemy.aiState = EnemyAiState.chase;
        }
        break;

      case EnemyAiState.retreat:
        if (distToPlayer > 360.0) {
          enemy.aiState = EnemyAiState.returnHome;
          break;
        }
        final Vector2 fleeDir = (enemy.position - player.position).normalized();
        enemy.velocity = fleeDir * (enemy.moveSpeed * 1.15);
        break;

      case EnemyAiState.search:
        if (canDetectPlayer) {
          enemy.aiState = EnemyAiState.chase;
          break;
        }
        enemy.stateTimer -= dt;
        if (enemy.lastKnownPlayerPos != null) {
          final Vector2 toLast = enemy.lastKnownPlayerPos! - enemy.position;
          if (toLast.length > 16.0) {
            enemy.velocity = toLast.normalized() * (enemy.moveSpeed * 0.7);
          } else {
            enemy.velocity.setZero();
            enemy.facingAngle += dt * 3.0;
          }
        }
        if (enemy.stateTimer <= 0) {
          enemy.aiState = EnemyAiState.returnHome;
        }
        break;

      case EnemyAiState.returnHome:
        if (canDetectPlayer && enemy.health >= enemy.maxHealth * 0.5) {
          enemy.aiState = EnemyAiState.chase;
          break;
        }
        final Vector2 toHome = enemy.homePosition - enemy.position;
        if (toHome.length < 20.0) {
          enemy.aiState = EnemyAiState.idle;
          enemy.stateTimer = 1.5;
          enemy.velocity.setZero();
        } else {
          enemy.velocity = toHome.normalized() * (enemy.moveSpeed * 0.75);
          enemy.health = min(enemy.maxHealth, enemy.health + 4.0 * dt);
        }
        break;

      case EnemyAiState.sleep:
        break;
    }

    // Inter-species rivalry: territorial beasts attack nearby wolves/scorpions when idle/wandering
    if (!canDetectPlayer &&
        enemy.personality == EnemyPersonality.territorial &&
        enemy.attackCooldown <= 0) {
      for (final EnemyEntity other in enemies) {
        if (other.id == enemy.id || !other.isAlive) continue;
        if (other.species != enemy.species &&
            enemy.position.distanceTo(other.position) < enemy.attackRange + other.radius) {
          other.health -= enemy.attackDamage * 0.6;
          other.hitFlashTimer = 0.14;
          enemy.attackCooldown = 1.8;
          break;
        }
      }
    }

    // Apply axis-separated sliding collision so enemies navigate around trees, rocks, and deep water
    if (enemy.velocity.length2 > 0.01) {
      enemy.facingAngle = atan2(enemy.velocity.y, enemy.velocity.x);
      enemy.animPhase += dt * 9.5;

      final Vector2 stepX =
          Vector2(enemy.position.x + enemy.velocity.x * dt, enemy.position.y);
      if (chunkManager.canMoveTo(stepX, enemy.radius)) {
        enemy.position.x = stepX.x;
      }

      final Vector2 stepY =
          Vector2(enemy.position.x, enemy.position.y + enemy.velocity.y * dt);
      if (chunkManager.canMoveTo(stepY, enemy.radius)) {
        enemy.position.y = stepY.y;
      }
    }
  }

  void _trySpawnNearPlayer({
    required PlayerState player,
    required ChunkManager chunkManager,
    required EnvironmentController environment,
    required void Function(String bossName) onBossEncountered,
  }) {
    final double angle = _rng.nextDouble() * pi * 2;
    final double dist = 420.0 + _rng.nextDouble() * 440.0;
    final Vector2 candidate =
        player.position + Vector2(cos(angle), sin(angle)) * dist;

    // Keep immediate starting meadow peaceful
    if (candidate.length < GameConfig.safeSpawnRadiusTiles * GameConfig.tileSize * 1.4) {
      return;
    }

    final BiomeType biome = chunkManager.getBiomeAtWorldPos(candidate);
    if (!biome.isWalkable || biome == BiomeType.shallowWater) return;
    if (!chunkManager.canMoveTo(candidate, 18.0)) return;

    final double distFromOriginTiles = candidate.length / GameConfig.tileSize;
    final bool canSpawnBoss = distFromOriginTiles > 26.0 &&
        !enemies.any((e) => e.isBoss) &&
        _rng.nextDouble() < 0.12;

    final EnemyEntity spawned = _createEnemyForBiome(
      biome: biome,
      position: candidate,
      playerLevel: player.level,
      isNight: environment.isNight,
      spawnBoss: canSpawnBoss,
    );

    enemies.add(spawned);
    if (spawned.isBoss) {
      onBossEncountered(spawned.name);
    }
  }

  EnemyEntity _createEnemyForBiome({
    required BiomeType biome,
    required Vector2 position,
    required int playerLevel,
    required bool isNight,
    required bool spawnBoss,
  }) {
    _spawnCounter++;
    final String id = 'enemy_${_spawnCounter}_${DateTime.now().microsecondsSinceEpoch}';
    final double scale = 1.0 + (playerLevel - 1) * 0.14 + (isNight ? 0.12 : 0.0);

    final List<Vector2> patrol = [
      position + Vector2(95, 0),
      position + Vector2(0, 95),
      position + Vector2(-95, 0),
    ];

    if (spawnBoss) {
      if (biome == BiomeType.snowyMountains) {
        return EnemyEntity(
          id: id,
          species: EnemySpecies.frostYetiBoss,
          name: 'Korgath, Frostpeak Yeti',
          personality: EnemyPersonality.apexBoss,
          isBoss: true,
          isRanged: false,
          nocturnalSleeper: false,
          position: position,
          patrolWaypoints: patrol,
          radius: 26.0,
          maxHealth: 240 * scale,
          attackDamage: 24 * scale,
          armor: 14,
          moveSpeed: 105,
          visionRange: 300,
          hearingRange: 340,
          attackRange: 54,
          primaryColor: const Color(0xFFCAE9FF),
          accentColor: const Color(0xFF4CC9F0),
          xpReward: 140,
          goldReward: 85,
          lootTable: {'gold_ore': 2, 'healing_salve': 2, 'iron_ingot': 2},
        );
      }
      if (biome == BiomeType.desert) {
        return EnemyEntity(
          id: id,
          species: EnemySpecies.sandWyrmBoss,
          name: 'Vaelor, Dune Sovereign',
          personality: EnemyPersonality.apexBoss,
          isBoss: true,
          isRanged: true,
          nocturnalSleeper: false,
          position: position,
          patrolWaypoints: patrol,
          radius: 26.0,
          maxHealth: 220 * scale,
          attackDamage: 22 * scale,
          armor: 12,
          moveSpeed: 100,
          visionRange: 320,
          hearingRange: 340,
          attackRange: 230,
          primaryColor: const Color(0xFFD97706),
          accentColor: const Color(0xFFFDE047),
          xpReward: 135,
          goldReward: 80,
          lootTable: {'gold_ingot': 1, 'healing_salve': 2},
        );
      }
      return EnemyEntity(
        id: id,
        species: EnemySpecies.ancientTreantBoss,
        name: 'Elderbark, Forest Guardian',
        personality: EnemyPersonality.apexBoss,
        isBoss: true,
        isRanged: false,
        nocturnalSleeper: false,
        position: position,
        patrolWaypoints: patrol,
        radius: 27.0,
        maxHealth: 230 * scale,
        attackDamage: 21 * scale,
        armor: 13,
        moveSpeed: 92,
        visionRange: 290,
        hearingRange: 320,
        attackRange: 56,
        primaryColor: const Color(0xFF2D6A4F),
        accentColor: const Color(0xFF95D5B2),
        xpReward: 130,
        goldReward: 75,
        lootTable: {'wood': 6, 'iron_ingot': 2, 'healing_salve': 1},
      );
    }

    switch (biome) {
      case BiomeType.desert:
        if (_rng.nextBool()) {
          return EnemyEntity(
            id: id,
            species: EnemySpecies.duneScorpion,
            name: 'Dune Scorpion',
            personality: EnemyPersonality.territorial,
            isBoss: false,
            isRanged: false,
            nocturnalSleeper: false,
            position: position,
            patrolWaypoints: const [],
            radius: 15.0,
            maxHealth: 52 * scale,
            attackDamage: 12 * scale,
            armor: 6,
            moveSpeed: 118,
            visionRange: 210,
            hearingRange: 230,
            attackRange: 38,
            primaryColor: const Color(0xFFB45309),
            accentColor: const Color(0xFFF59E0B),
            xpReward: 26,
            goldReward: 10,
            lootTable: {'fiber': 2, 'wild_berries': 1},
          );
        }
        return EnemyEntity(
          id: id,
          species: EnemySpecies.sandRaider,
          name: 'Sand Raider',
          personality: EnemyPersonality.tacticalRanged,
          isBoss: false,
          isRanged: true,
          nocturnalSleeper: false,
          position: position,
          patrolWaypoints: patrol,
          radius: 15.0,
          maxHealth: 58 * scale,
          attackDamage: 11 * scale,
          armor: 4,
          moveSpeed: 124,
          visionRange: 255,
          hearingRange: 260,
          attackRange: 210,
          primaryColor: const Color(0xFF92400E),
          accentColor: const Color(0xFFFBBF24),
          xpReward: 32,
          goldReward: 15,
          lootTable: {'iron_arrow': 4, 'waterskin_full': 1},
        );

      case BiomeType.swamp:
        return EnemyEntity(
          id: id,
          species: EnemySpecies.mireBogling,
          name: 'Mire Bogling',
          personality: EnemyPersonality.tacticalRanged,
          isBoss: false,
          isRanged: true,
          nocturnalSleeper: false,
          position: position,
          patrolWaypoints: const [],
          radius: 15.0,
          maxHealth: 54 * scale,
          attackDamage: 11 * scale,
          armor: 3,
          moveSpeed: 102,
          visionRange: 235,
          hearingRange: 240,
          attackRange: 195,
          primaryColor: const Color(0xFF3F6212),
          accentColor: const Color(0xFFA3E635),
          xpReward: 28,
          goldReward: 12,
          lootTable: {'fiber': 2, 'healing_salve': 1},
        );

      case BiomeType.snowyMountains:
        return EnemyEntity(
          id: id,
          species: EnemySpecies.frostTroll,
          name: 'Frost Troll',
          personality: EnemyPersonality.territorial,
          isBoss: false,
          isRanged: false,
          nocturnalSleeper: false,
          position: position,
          patrolWaypoints: patrol,
          radius: 19.0,
          maxHealth: 85 * scale,
          attackDamage: 16 * scale,
          armor: 8,
          moveSpeed: 98,
          visionRange: 225,
          hearingRange: 250,
          attackRange: 44,
          primaryColor: const Color(0xFF64748B),
          accentColor: const Color(0xFF38BDF8),
          xpReward: 42,
          goldReward: 18,
          lootTable: {'stone': 3, 'iron_ore': 1},
        );

      case BiomeType.forest:
      case BiomeType.grassland:
      case BiomeType.beach:
      default:
        final double roll = _rng.nextDouble();
        if (roll < 0.38) {
          return EnemyEntity(
            id: id,
            species: EnemySpecies.wildBoar,
            name: 'Wild Tusk Boar',
            personality: EnemyPersonality.territorial,
            isBoss: false,
            isRanged: false,
            nocturnalSleeper: true,
            position: position,
            patrolWaypoints: const [],
            radius: 15.0,
            maxHealth: 45 * scale,
            attackDamage: 10 * scale,
            armor: 2,
            moveSpeed: 122,
            visionRange: 195,
            hearingRange: 220,
            attackRange: 36,
            primaryColor: const Color(0xFF6D4C41),
            accentColor: const Color(0xFFD7CCC8),
            xpReward: 22,
            goldReward: 8,
            lootTable: {'wild_berries': 2, 'fiber': 1},
          );
        } else if (roll < 0.72) {
          return EnemyEntity(
            id: id,
            species: EnemySpecies.timberWolf,
            name: 'Timber Wolf',
            personality: EnemyPersonality.aggressivePack,
            isBoss: false,
            isRanged: false,
            nocturnalSleeper: true,
            position: position,
            patrolWaypoints: const [],
            radius: 14.0,
            maxHealth: 48 * scale,
            attackDamage: 12 * scale,
            armor: 2,
            moveSpeed: 144,
            visionRange: 235,
            hearingRange: 270,
            attackRange: 36,
            primaryColor: const Color(0xFF475569),
            accentColor: const Color(0xFFCBD5E1),
            xpReward: 25,
            goldReward: 10,
            lootTable: {'fiber': 2},
          );
        } else {
          return EnemyEntity(
            id: id,
            species: EnemySpecies.forestBandit,
            name: 'Forest Bandit',
            personality: EnemyPersonality.cowardlyScavenger,
            isBoss: false,
            isRanged: false,
            nocturnalSleeper: false,
            position: position,
            patrolWaypoints: patrol,
            radius: 15.0,
            maxHealth: 62 * scale,
            attackDamage: 13 * scale,
            armor: 5,
            moveSpeed: 130,
            visionRange: 245,
            hearingRange: 255,
            attackRange: 40,
            primaryColor: const Color(0xFF7F1D1D),
            accentColor: const Color(0xFFFCA5A5),
            xpReward: 34,
            goldReward: 18,
            lootTable: {'iron_arrow': 4, 'healing_salve': 1},
          );
        }
    }
  }
}