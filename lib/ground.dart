import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'flappy_bird_game.dart';

/// Ground component - the bottom boundary of the game
class Ground extends PositionComponent with HasGameRef<FlappyBirdGame> {
  final double groundHeight = 80.0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // Position ground at bottom of screen
    size = Vector2(gameRef.size.x, groundHeight);
    position = Vector2(0, gameRef.size.y - groundHeight);
    
    // Create ground rectangle
    final ground = RectangleComponent(
      size: size,
      paint: Paint()..color = Colors.brown.shade600,
    );
    add(ground);
    
    // Add grass on top
    final grass = RectangleComponent(
      size: Vector2(size.x, 10),
      paint: Paint()..color = Colors.green.shade700,
      position: Vector2.zero(),
    );
    add(grass);
  }
}
