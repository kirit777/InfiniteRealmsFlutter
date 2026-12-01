import 'dart:math';
import 'package:flame/components.dart';

class LootDrop {
  final String id;
  final String itemId;
  final int quantity;
  final Vector2 position;
  Vector2 velocity;
  double zHeight;
  double zVelocity;
  double age;

  LootDrop({
    required this.id,
    required this.itemId,
    required this.quantity,
    required this.position,
    required Random rng,
  })  : velocity = Vector2(
          (rng.nextDouble() - 0.5) * 150,
          (rng.nextDouble() - 0.5) * 150,
        ),
        zHeight = 6.0,
        zVelocity = 135.0 + rng.nextDouble() * 55.0,
        age = 0.0;

  void update(double dt) {
    age += dt;
    // Horizontal friction damping
    position.addScaled(velocity, dt);
    velocity.scale(pow(0.04, dt).toDouble());

    // Vertical bounce arc
    if (zHeight > 0 || zVelocity > 0) {
      zHeight += zVelocity * dt;
      zVelocity -= 460.0 * dt;
      if (zHeight <= 0) {
        zHeight = 0;
        if (zVelocity.abs() > 45) {
          zVelocity = -zVelocity * 0.42;
        } else {
          zVelocity = 0;
        }
      }
    }
  }
}