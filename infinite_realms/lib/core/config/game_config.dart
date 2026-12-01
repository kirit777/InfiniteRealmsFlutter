class GameConfig {
  GameConfig._();

  // World & Chunk Dimensions
  static const double tileSize = 48.0;
  static const int chunkSize = 16; // 16x16 tiles = 768x768 world px
  static const double chunkPixelSize = tileSize * chunkSize;

  // Streaming & Memory Management
  static const int activeChunkRadius = 2; // 5x5 active chunks around player
  static const int unloadChunkRadius = 4; // Dispose pictures beyond 4 chunks
  static const int safeSpawnRadiusTiles = 5;

  // Player Physics & Vitals
  static const double playerRadius = 15.0;
  static const double walkSpeed = 165.0;
  static const double sprintMultiplier = 1.58;
  static const double dodgeSpeed = 460.0;
  static const double dodgeDuration = 0.22;
  static const double dodgeCooldown = 1.10;
  static const double dodgeStaminaCost = 22.0;

  static const double baseMaxHealth = 100.0;
  static const double baseMaxStamina = 100.0;
  static const double baseMaxHunger = 100.0;
  static const double baseMaxThirst = 100.0;

  static const double staminaDrainPerSec = 18.0;
  static const double staminaRegenPerSec = 14.0;
  static const double hungerDrainPerSec = 0.22;
  static const double thirstDrainPerSec = 0.32;

  // Day/Night & Weather Cycle
  static const double fullDaySeconds = 360.0; // 6 real minutes = 24 in-game hours
  static const double startHour = 8.0; // Start at 08:00 AM
  static const double weatherChangeInterval = 75.0;
}