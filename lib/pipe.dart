import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'flappy_bird_game.dart';

/// Individual pipe section that can collide with the bird
class PipeSection extends SpriteComponent with CollisionCallbacks {
  final bool flipY;
  
  PipeSection({
    required Vector2 size,
    required Vector2 position,
    required Sprite sprite,
    this.flipY = false,
  }) : super(
          size: size,
          position: position,
          sprite: sprite,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Add a smaller hitbox that only covers the actual pipe, not the full sprite width
    // Assuming the pipe images have some transparent padding, we reduce the hitbox
    add(RectangleHitbox(
      size: Vector2(size.x * 0.7, size.y), // 70% of width to account for transparent edges
      position: Vector2(size.x * 0.15, 0), // Center the smaller hitbox
    ));
  }
  
  @override
  void render(Canvas canvas) {
    if (flipY) {
      canvas.save();
      canvas.scale(1, -1);
      canvas.translate(0, -size.y);
      super.render(canvas);
      canvas.restore();
    } else {
      super.render(canvas);
    }
    
    // Draw collision boundary border
    final paint = Paint()
      ..color = Colors.red.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    
    // Get the actual hitbox size (70% of width, centered)
    final hitboxWidth = size.x * 0.7;
    final hitboxOffsetX = size.x * 0.15;
    
    canvas.drawRect(
      Rect.fromLTWH(hitboxOffsetX, 0, hitboxWidth, size.y),
      paint,
    );
  }
}

/// Pipe component - obstacles that move from right to left
class Pipe extends PositionComponent with HasGameRef<FlappyBirdGame> {
  // Pipe properties
  final double pipeWidth = 120.0;
  final double gapHeight; // Gap between top and bottom pipes
  final double gapCenterY;
  final double gameWidth;
  
  double speed; // Pixels per second
  bool scored = false; // Track if player has passed this pipe
  
  // Pipe components
  late PipeSection topPipe;
  late PipeSection bottomPipe;

  Pipe({
    required this.gapCenterY,
    required this.gameWidth,
    this.speed = 150.0,
    this.gapHeight = 180.0,
  });

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    try {
      // Position pipe at right edge of screen
      position = Vector2(gameWidth, 0);
      
      // Calculate pipe heights
      final topPipeHeight = gapCenterY - gapHeight / 2;
      final bottomPipeY = gapCenterY + gapHeight / 2;
      final bottomPipeHeight = gameRef.size.y - 80 - bottomPipeY; // 80 is ground height
      
      // Ensure top pipe has minimum height
      if (topPipeHeight <= 0) {
        print('Warning: Top pipe height is $topPipeHeight');
        return;
      }
      
      // Load pipe sprites
      final topPipeSprite = await gameRef.loadSprite('pillar_1.png');
      final bottomPipeSprite = await gameRef.loadSprite('pillar_2.png');
      
      // Create top pipe with collision (pillar_1 - flipped vertically)
      // The pipe extends from y=0 down to y=topPipeHeight
      topPipe = PipeSection(
        size: Vector2(pipeWidth, topPipeHeight),
        position: Vector2(0, 0),
        sprite: topPipeSprite,
        flipY: true,
      );
      topPipe.anchor = Anchor.topLeft;
      await add(topPipe);
      
      // Create bottom pipe with collision (pillar_2)
      bottomPipe = PipeSection(
        size: Vector2(pipeWidth, bottomPipeHeight),
        position: Vector2(0, bottomPipeY),
        sprite: bottomPipeSprite,
        flipY: false,
      );
      bottomPipe.anchor = Anchor.topLeft;
      await add(bottomPipe);
    } catch (e) {
      print('Error loading pipe: $e');
      // Remove this pipe if it fails to load
      removeFromParent();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Move pipe to the left
    position.x -= speed * dt;
    
    // Remove pipe when it goes off screen
    if (position.x < -pipeWidth) {
      removeFromParent();
    }
  }
}
