import 'package:flame/components.dart';
import 'package:flutter/material.dart';

enum EnemySpecies {
  wildBoar,
  timberWolf,
  forestBandit,
  duneScorpion,
  sandRaider,
  mireBogling,
  frostTroll,
  ancientTreantBoss,
  sandWyrmBoss,
  frostYetiBoss,
}

enum EnemyAiState {
  idle,
  wander,
  patrol,
  chase,
  attack,
  dodge,
  retreat,
  returnHome,
  search,
  sleep,
}

enum EnemyPersonality {
  territorial,
  aggressivePack,
  tacticalRanged,
  cowardlyScavenger,
  apexBoss,
}

class EnemyEntity {
  final String id;
  final EnemySpecies species;
  final String name;
  final EnemyPersonality personality;
  final bool isBoss;
  final bool isRanged;
  final bool nocturnalSleeper;

  Vector2 position;
  final Vector2 homePosition;
  Vector2 velocity;
  Vector2? lastKnownPlayerPos;
  final List<Vector2> patrolWaypoints;
  int currentWaypointIndex;
  double facingAngle;

  final double radius;
  double health;
  final double maxHealth;
  final double attackDamage;
  final double armor;
  final double moveSpeed;
  final double visionRange;
  final double hearingRange;
  final double attackRange;
  final Color primaryColor;
  final Color accentColor;

  final int xpReward;
  final int goldReward;
  final Map<String, int> lootTable;

  EnemyAiState aiState;
  double stateTimer;
  double attackCooldown;
  double dodgeCooldown;
  double hitFlashTimer;
  double animPhase;

  EnemyEntity({
    required this.id,
    required this.species,
    required this.name,
    required this.personality,
    required this.isBoss,
    required this.isRanged,
    required this.nocturnalSleeper,
    required this.position,
    required this.patrolWaypoints,
    required this.radius,
    required this.maxHealth,
    required this.attackDamage,
    required this.armor,
    required this.moveSpeed,
    required this.visionRange,
    required this.hearingRange,
    required this.attackRange,
    required this.primaryColor,
    required this.accentColor,
    required this.xpReward,
    required this.goldReward,
    required this.lootTable,
    this.facingAngle = 0.0,
    this.aiState = EnemyAiState.wander,
    this.stateTimer = 1.5,
  })  : homePosition = position.clone(),
        velocity = Vector2.zero(),
        currentWaypointIndex = 0,
        health = maxHealth,
        attackCooldown = 0.0,
        dodgeCooldown = 0.0,
        hitFlashTimer = 0.0,
        animPhase = 0.0;

  bool get isAlive => health > 0;
}