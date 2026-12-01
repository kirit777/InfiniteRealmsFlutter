import 'package:flame/components.dart';
import '../core/config/game_config.dart';

class PlayerState {
  Vector2 position;
  Vector2 velocity;
  double facingAngle;

  double health;
  double maxHealth;
  double stamina;
  double maxStamina;
  double hunger;
  double maxHunger;
  double thirst;
  double maxThirst;

  int level;
  int xp;
  int xpToNextLevel;
  int gold;

  bool isSprinting;
  bool isDodging;
  double dodgeTimer;
  double dodgeCooldownTimer;
  Vector2 dodgeDirection;

  bool isAttacking;
  double attackAnimTimer;
  double invulnerabilityTimer;
  double hitFlashTimer;

  // 3-Hit Aether Shockwave Combo State
  int comboCount;
  double comboResetTimer;
  double shockwaveTimer;
  Vector2 shockwaveOrigin;

  PlayerState({
    Vector2? position,
    this.facingAngle = 0.0,
    this.health = GameConfig.baseMaxHealth,
    this.maxHealth = GameConfig.baseMaxHealth,
    this.stamina = GameConfig.baseMaxStamina,
    this.maxStamina = GameConfig.baseMaxStamina,
    this.hunger = GameConfig.baseMaxHunger,
    this.maxHunger = GameConfig.baseMaxHunger,
    this.thirst = GameConfig.baseMaxThirst,
    this.maxThirst = GameConfig.baseMaxThirst,
    this.level = 1,
    this.xp = 0,
    this.xpToNextLevel = 100,
    this.gold = 25,
    this.isSprinting = false,
    this.isDodging = false,
    this.dodgeTimer = 0.0,
    this.dodgeCooldownTimer = 0.0,
    this.isAttacking = false,
    this.attackAnimTimer = 0.0,
    this.invulnerabilityTimer = 0.0,
    this.hitFlashTimer = 0.0,
    this.comboCount = 0,
    this.comboResetTimer = 0.0,
    this.shockwaveTimer = 0.0,
  })  : position = position ?? Vector2.zero(),
        velocity = Vector2.zero(),
        dodgeDirection = Vector2(1, 0),
        shockwaveOrigin = Vector2.zero();

  bool get isAlive => health > 0;
  bool get isInvulnerable => isDodging || invulnerabilityTimer > 0;
  bool get canDodge =>
      !isDodging &&
      dodgeCooldownTimer <= 0 &&
      stamina >= GameConfig.dodgeStaminaCost;

  bool grantXp(int amount) {
    xp += amount;
    bool leveledUp = false;
    while (xp >= xpToNextLevel) {
      xp -= xpToNextLevel;
      level++;
      xpToNextLevel = (xpToNextLevel * 1.35).round();
      maxHealth += 12.0;
      maxStamina += 8.0;
      health = maxHealth;
      stamina = maxStamina;
      leveledUp = true;
    }
    return leveledUp;
  }

  void respawnAtOrigin() {
    position.setZero();
    velocity.setZero();
    health = maxHealth;
    stamina = maxStamina;
    hunger = max(hunger, maxHunger * 0.65);
    thirst = max(thirst, maxThirst * 0.65);
    invulnerabilityTimer = 2.0;
    isDodging = false;
    isAttacking = false;
    comboCount = 0;
  }

  double max(double a, double b) => a > b ? a : b;
}