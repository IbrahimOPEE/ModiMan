import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'flappy_bird_game.dart';

/// Cloud component for background decoration
class Cloud extends PositionComponent with HasGameRef<FlappyBirdGame> {
  final double speed;
  final double cloudSize;
  
  Cloud({
    required Vector2 position,
    required this.speed,
    required this.cloudSize,
  }) : super(position: position, size: Vector2(cloudSize, cloudSize * 0.6));

  @override
  void update(double dt) {
    super.update(dt);
    
    // Move cloud to the left
    position.x -= speed * dt;
    
    // Remove cloud when it goes off screen
    if (position.x < -size.x) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.6)
      ..style = PaintingStyle.fill;
    
    // Draw cloud as overlapping circles
    canvas.drawCircle(Offset(cloudSize * 0.25, cloudSize * 0.3), cloudSize * 0.25, paint);
    canvas.drawCircle(Offset(cloudSize * 0.5, cloudSize * 0.2), cloudSize * 0.3, paint);
    canvas.drawCircle(Offset(cloudSize * 0.75, cloudSize * 0.3), cloudSize * 0.25, paint);
  }
}
