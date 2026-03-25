import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'flappy_bird_game.dart';
import 'pipe.dart';

/// Bird component - the player character
class Bird extends SpriteComponent with HasGameRef<FlappyBirdGame>, CollisionCallbacks {
  // Physics constants
  static const double gravity = 980.0; // Pixels per second squared (realistic gravity)
  static const double jumpVelocity = -350.0; // Pixels per second (upward)
  static const double maxFallSpeed = 500.0; // Terminal velocity
  
  // Bird properties
  static const double birdSize = 70.0;
  double velocity = 0; // Current vertical velocity
  bool isFalling = false;
  
  // Visual rotation based on velocity
  double targetRotation = 0;

  Bird() : super(anchor: Anchor.center, size: Vector2.all(birdSize));

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    try {
      // Load bird sprite (case-sensitive on Android)
      sprite = await gameRef.loadSprite('bird.png');
    } catch (e) {
      print('Error loading bird sprite: $e');
      // Create a fallback colored rectangle if sprite fails to load
      sprite = null;
    }
    
    // Set bird position
    position = Vector2(gameRef.size.x * 0.3, gameRef.size.y / 2);
    
    // Add collision detection (circular hitbox for better gameplay)
    add(CircleHitbox(radius: birdSize * 0.4));
  }
  
  @override
  void render(Canvas canvas) {
    if (sprite != null) {
      super.render(canvas);
    } else {
      // Fallback rendering if sprite failed to load
      final paint = Paint()..color = const Color(0xFFFDB931);
      canvas.drawCircle(
        Offset(size.x / 2, size.y / 2),
        birdSize / 2,
        paint,
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Only apply physics if game has started
    if (!isFalling) return;
    
    // Apply gravity (increase downward velocity)
    velocity += gravity * dt;
    
    // Clamp velocity to max fall speed
    if (velocity > maxFallSpeed) {
      velocity = maxFallSpeed;
    }
    
    // Update position based on velocity
    position.y += velocity * dt;
    
    // Update rotation based on velocity (tilt bird)
    if (velocity < 0) {
      // Going up - tilt upward
      targetRotation = -0.4;
    } else {
      // Falling - tilt downward
      targetRotation = 0.6;
    }
    
    // Smooth rotation interpolation
    angle += (targetRotation - angle) * 5 * dt;
    
    // Check collision with ground
    if (position.y >= gameRef.size.y - 80 - birdSize / 2) {
      gameRef.endGame();
    }
    
    // Check collision with ceiling
    if (position.y <= birdSize / 2) {
      position.y = birdSize / 2;
      velocity = 0;
    }
  }

  /// Makes the bird jump upward
  void jump() {
    velocity = jumpVelocity;
  }

  /// Starts applying gravity to the bird
  void startFalling() {
    isFalling = true;
  }

  /// Resets bird to initial state
  void reset() {
    position = Vector2(gameRef.size.x * 0.3, gameRef.size.y / 2);
    velocity = 0;
    angle = 0;
    targetRotation = 0;
    isFalling = false;
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    
    // End game on collision with pipe section
    if (other is PipeSection) {
      gameRef.endGame();
    }
  }
}
