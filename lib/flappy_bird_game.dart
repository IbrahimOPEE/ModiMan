import 'dart:async';
import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bird.dart';
import 'pipe.dart';
import 'ground.dart';
import 'cloud.dart';

/// Main game class that manages the game loop and state
class FlappyBirdGame extends FlameGame with TapCallbacks, HasCollisionDetection {
  // Game state
  late Bird bird;
  late Ground ground;
  int score = 0;
  int bestScore = 0;
  int combo = 0; // Track consecutive successful passes
  bool isGameOver = false;
  bool hasStarted = false;
  bool isRestarting = false; // Prevent multiple restart attempts
  
  // Pipe spawning
  double pipeSpawnTimer = 0;
  double pipeSpawnInterval = 2.0; // Spawn pipe every 2 seconds (will decrease with score)
  final Random random = Random();
  double lastPipeY = 0; // Track last pipe position for consistency
  double pipeSpeed = 150.0; // Initial pipe speed (will increase with score)
  
  // Cloud spawning
  double cloudSpawnTimer = 0;
  double cloudSpawnInterval = 3.0; // Spawn cloud every 3 seconds
  
  // Background scrolling
  late SpriteComponent background1;
  late SpriteComponent background2;
  final double backgroundSpeed = 30.0; // Pixels per second
  
  // Screen shake
  Vector2 cameraOffset = Vector2.zero();
  double shakeIntensity = 0;
  
  // Audio
  bool isMusicPlaying = false;
  AudioPlayer? gameOverAudioPlayer;
  int currentBgmIndex = 0; // Track which BGM to play next
  
  // UI components
  late TextComponent scoreText;
  late TextComponent comboText;
  RectangleComponent? gameOverOverlay; // Make nullable to recreate each time
  RectangleComponent? getReadyOverlay; // Make nullable to recreate each time
  late TextComponent restartText;

  FlappyBirdGame() : super();

  @override
  Color backgroundColor() => const Color(0xFF0099CC);

  @override
  Future<void> onLoad() async {
    try {
      await super.onLoad();
      
      // Initialize audio
      try {
        FlameAudio.bgm.initialize();
      } catch (e) {
        print('Error initializing audio: $e');
      }
      
      // Load best score from local storage
      await _loadBestScore();
      
      // Add scrolling background images at the bottom
      try {
        final bgSprite = await loadSprite('bg.jpg');
        final bgWidth = bgSprite.image.width.toDouble();
        final bgHeight = bgSprite.image.height.toDouble();
        
        // Calculate position to place background at bottom
        final bgYPosition = size.y - bgHeight - 80; // 80 is ground height
        
        // First background - positioned at bottom
        background1 = SpriteComponent(
          sprite: bgSprite,
          size: Vector2(bgWidth, bgHeight),
          position: Vector2(0, bgYPosition),
          priority: -1,
        );
        await add(background1);
        
        // Second background (positioned to the right of the first)
        background2 = SpriteComponent(
          sprite: bgSprite,
          size: Vector2(bgWidth, bgHeight),
          position: Vector2(bgWidth, bgYPosition),
          priority: -1,
        );
        await add(background2);
      } catch (e) {
        print('Error loading background: $e');
        // Create fallback backgrounds
        background1 = SpriteComponent(
          size: Vector2(size.x, 200),
          position: Vector2(0, size.y - 280),
          priority: -1,
        );
        background2 = SpriteComponent(
          size: Vector2(size.x, 200),
          position: Vector2(size.x, size.y - 280),
          priority: -1,
        );
        await add(background1);
        await add(background2);
      }
      
      // Initialize bird
      bird = Bird();
      bird.priority = 10; // Render on top
      await add(bird);
      
      // Initialize ground
      ground = Ground();
      ground.priority = 5; // Render above background
      await add(ground);
      
      // Initialize score text
      scoreText = TextComponent(
        text: '0',
        textRenderer: TextPaint(
          style: const TextStyle(
            color: Colors.white,
            fontSize: 48,
            fontFamily: '04B_19',
            shadows: [
              Shadow(
                blurRadius: 4,
                color: Colors.black,
                offset: Offset(2, 2),
              ),
            ],
          ),
        ),
        position: Vector2(size.x / 2, 120),
        anchor: Anchor.center,
        priority: 100, // Render on top of everything
      );
      await add(scoreText);
      
      // Initialize combo text (hidden initially)
      comboText = TextComponent(
        text: '',
        textRenderer: TextPaint(
          style: const TextStyle(
            color: Color(0xFFFDB931),
            fontSize: 32,
            fontFamily: '04B_19',
            shadows: [
              Shadow(
                blurRadius: 4,
                color: Colors.black,
                offset: Offset(2, 2),
              ),
            ],
          ),
        ),
        position: Vector2(size.x / 2, 170),
        anchor: Anchor.center,
        priority: 100,
      );
      comboText.scale = Vector2.zero();
      await add(comboText);
      
      // Initialize "Get Ready" overlay
      await _createGetReadyOverlay();
    } catch (e) {
      print('Critical error in onLoad: $e');
      rethrow;
    }
  }
  
  /// Load best score from local storage
  Future<void> _loadBestScore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      bestScore = prefs.getInt('bestScore') ?? 0;
    } catch (e) {
      print('Error loading best score: $e');
      bestScore = 0;
    }
  }
  
  /// Save best score to local storage
  Future<void> _saveBestScore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('bestScore', bestScore);
    } catch (e) {
      print('Error saving best score: $e');
    }
  }
  
  /// Creates the "Get Ready" overlay with instructions
  Future<void> _createGetReadyOverlay() async {
    // Remove existing overlay if present
    if (getReadyOverlay != null && getReadyOverlay!.isMounted) {
      getReadyOverlay!.removeFromParent();
    }
    
    getReadyOverlay = RectangleComponent(
      size: size,
      paint: Paint()..color = Colors.transparent,
      priority: 99,
    );
    
    // "Get Ready" text (no background boxes)
    final getReadyText = TextComponent(
      text: 'Get Ready',
      textRenderer: TextPaint(
        style: TextStyle(
          color: const Color(0xFFFDB931), // Yellow/Gold
          fontSize: 48,
          fontFamily: '04B_19',
          shadows: [
            Shadow(
              blurRadius: 0,
              color: Colors.brown.shade800,
              offset: const Offset(4, 4),
            ),
            Shadow(
              blurRadius: 0,
              color: Colors.white,
              offset: const Offset(2, 2),
            ),
          ],
        ),
      ),
      position: Vector2(size.x / 2, 180),
      anchor: Anchor.center,
    );
    getReadyOverlay!.add(getReadyText);
    
    // Up arrow icon
    final upArrow = TextComponent(
      text: '↑',
      textRenderer: TextPaint(
        style: TextStyle(
          color: Colors.brown.shade800,
          fontSize: 60,
          fontWeight: FontWeight.bold,
        ),
      ),
      position: Vector2(size.x / 2, size.y - 220),
      anchor: Anchor.center,
    );
    getReadyOverlay!.add(upArrow);
    
    // "Tap! Tap!" button
    final tapButton = _createTapButton(Vector2(size.x / 2, size.y - 120));
    getReadyOverlay!.add(tapButton);
    
    await add(getReadyOverlay!);
  }
  
  /// Creates the "Tap! Tap!" button component
  PositionComponent _createTapButton(Vector2 position) {
    final button = RectangleComponent(
      size: Vector2(160, 50),
      position: position,
      anchor: Anchor.center,
      paint: Paint()..color = Colors.red,
    );
    
    // White border
    final border = RectangleComponent(
      size: Vector2(160, 50),
      position: Vector2(80, 25),
      anchor: Anchor.center,
      paint: Paint()
        ..color = Colors.transparent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
    button.add(border);
    
    // Text
    final text = TextComponent(
      text: 'Tap! Tap!',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 28,
          fontFamily: '04B_19',
          letterSpacing: 2,
        ),
      ),
      position: Vector2(80, 25),
      anchor: Anchor.center,
    );
    button.add(text);
    
    return button;
  }
  
  /// Creates the "Game Over" overlay with score card and buttons
  Future<void> _createGameOverOverlay() async {
    // Remove existing overlay if present
    if (gameOverOverlay != null && gameOverOverlay!.isMounted) {
      gameOverOverlay!.removeFromParent();
    }
    
    gameOverOverlay = RectangleComponent(
      size: size,
      paint: Paint()..color = Colors.transparent,
      priority: 99,
    );
    
    // "Game Over" text (no background boxes, just styled text)
    final gameOverText = TextComponent(
      text: 'Game Over',
      textRenderer: TextPaint(
        style: TextStyle(
          color: const Color(0xFFFDB931), // Yellow/Gold
          fontSize: 48,
          fontFamily: '04B_19',
          shadows: [
            Shadow(
              blurRadius: 0,
              color: Colors.brown.shade800,
              offset: const Offset(4, 4),
            ),
            Shadow(
              blurRadius: 0,
              color: Colors.white,
              offset: const Offset(2, 2),
            ),
          ],
        ),
      ),
      position: Vector2(size.x / 2, 180),
      anchor: Anchor.center,
    );
    gameOverOverlay!.add(gameOverText);
    
    // Score card background
    final scoreCard = RectangleComponent(
      size: Vector2(size.x * 0.8, 120),
      position: Vector2(size.x / 2, size.y / 2 - 20),
      anchor: Anchor.center,
      paint: Paint()..color = const Color(0xFFE8D4A0), // Beige/tan color
    );
    
    // Brown border for score card
    final cardBorder = RectangleComponent(
      size: Vector2(size.x * 0.8, 120),
      position: Vector2(size.x * 0.4, 60),
      anchor: Anchor.center,
      paint: Paint()
        ..color = Colors.transparent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Colors.brown.shade800,
    );
    scoreCard.add(cardBorder);
    
    // Yellow inner border
    final innerBorder = RectangleComponent(
      size: Vector2(size.x * 0.8 - 12, 108),
      position: Vector2(size.x * 0.4, 60),
      anchor: Anchor.center,
      paint: Paint()
        ..color = Colors.transparent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFFDB931),
    );
    scoreCard.add(innerBorder);
    
    // Left side - "SCORE" label
    final scoreLabel = TextComponent(
      text: 'SCORE',
      textRenderer: TextPaint(
        style: TextStyle(
          color: const Color(0xFFD4A574),
          fontSize: 24,
          fontFamily: '04B_19',
        ),
      ),
      position: Vector2(size.x * 0.25, 40),
      anchor: Anchor.center,
    );
    scoreCard.add(scoreLabel);
    
    // Left side - Current score value
    final scoreValue = TextComponent(
      text: score.toString(),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.black,
          fontSize: 36,
          fontFamily: '04B_19',
        ),
      ),
      position: Vector2(size.x * 0.25, 80),
      anchor: Anchor.center,
    );
    scoreCard.add(scoreValue);
    
    // Right side - "BEST" label
    final bestLabel = TextComponent(
      text: 'BEST',
      textRenderer: TextPaint(
        style: TextStyle(
          color: const Color(0xFFD4A574),
          fontSize: 24,
          fontFamily: '04B_19',
        ),
      ),
      position: Vector2(size.x * 0.55, 40),
      anchor: Anchor.center,
    );
    scoreCard.add(bestLabel);
    
    // Right side - Best score value
    final bestValue = TextComponent(
      text: bestScore.toString(),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.black,
          fontSize: 36,
          fontFamily: '04B_19',
        ),
      ),
      position: Vector2(size.x * 0.55, 80),
      anchor: Anchor.center,
    );
    scoreCard.add(bestValue);
    
    gameOverOverlay!.add(scoreCard);
    
    // Restart button (centered)
    final restartButton = _createGameOverButton('Restart', Vector2(size.x / 2, size.y / 2 + 150));
    gameOverOverlay!.add(restartButton);
    
    await add(gameOverOverlay!);
  }
  
  /// Creates a text box for "Game" or "Over"
  PositionComponent _createGameOverTextBox(String text, Vector2 position) {
    final width = text == 'Game' ? 140.0 : 160.0;
    final container = RectangleComponent(
      size: Vector2(width, 70),
      position: position,
      anchor: Anchor.center,
      paint: Paint()..color = const Color(0xFFFDB931),
    );
    
    // White border
    final border = RectangleComponent(
      size: Vector2(width, 70),
      position: Vector2(width / 2, 35),
      anchor: Anchor.center,
      paint: Paint()
        ..color = Colors.transparent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.white,
    );
    container.add(border);
    
    // Brown shadow
    final shadow = RectangleComponent(
      size: Vector2(width, 70),
      position: Vector2(width / 2 + 4, 39),
      anchor: Anchor.center,
      paint: Paint()
        ..color = Colors.transparent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = Colors.brown.shade800,
    );
    container.add(shadow);
    
    // Text
    final textComponent = TextComponent(
      text: text,
      textRenderer: TextPaint(
        style: TextStyle(
          color: Colors.brown.shade800,
          fontSize: 40,
          fontFamily: '04B_19',
          height: 1.0,
        ),
      ),
      position: Vector2(width / 2, 35),
      anchor: Anchor.center,
    );
    container.add(textComponent);
    
    return container;
  }
  
  /// Creates OK button
  PositionComponent _createGameOverButton(String text, Vector2 position) {
    final button = RectangleComponent(
      size: Vector2(180, 50),
      position: position,
      anchor: Anchor.center,
      paint: Paint()..color = const Color(0xFFFF6B35), // Orange
    );
    
    // White border
    final border = RectangleComponent(
      size: Vector2(180, 50),
      position: Vector2(90, 25),
      anchor: Anchor.center,
      paint: Paint()
        ..color = Colors.transparent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
    button.add(border);
    
    // Text
    final textComponent = TextComponent(
      text: text,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontFamily: '04B_19',
          letterSpacing: 2,
        ),
      ),
      position: Vector2(90, 25),
      anchor: Anchor.center,
    );
    button.add(textComponent);
    
    return button;
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Safety check: remove game over overlay if it exists but game is not over
    if (!isGameOver && gameOverOverlay != null && gameOverOverlay!.isMounted) {
      gameOverOverlay!.removeFromParent();
      gameOverOverlay = null;
    }
    
    // Update screen shake
    if (shakeIntensity > 0) {
      cameraOffset = Vector2(
        (random.nextDouble() - 0.5) * shakeIntensity,
        (random.nextDouble() - 0.5) * shakeIntensity,
      );
      shakeIntensity *= 0.9; // Decay
      if (shakeIntensity < 0.1) {
        shakeIntensity = 0;
        cameraOffset = Vector2.zero();
      }
      camera.viewfinder.position = cameraOffset;
    }
    
    // Only scroll background when game is active
    if (hasStarted && !isGameOver) {
      // Scroll background
      background1.position.x -= backgroundSpeed * dt;
      background2.position.x -= backgroundSpeed * dt;
      
      // Get background width
      final bgWidth = background1.size.x;
      
      // Reset background positions for infinite scroll
      if (background1.position.x <= -bgWidth) {
        background1.position.x = background2.position.x + bgWidth;
      }
      if (background2.position.x <= -bgWidth) {
        background2.position.x = background1.position.x + bgWidth;
      }
      
      // Spawn pipes at intervals
      pipeSpawnTimer += dt;
      if (pipeSpawnTimer >= pipeSpawnInterval) {
        spawnPipe();
        pipeSpawnTimer = 0;
      }
      
      // Spawn clouds at intervals
      cloudSpawnTimer += dt;
      if (cloudSpawnTimer >= cloudSpawnInterval) {
        spawnCloud();
        cloudSpawnTimer = 0;
      }
      
      // Check if bird passed a pipe (for scoring)
      checkScore();
    }
  }

  /// Spawns a new pipe pair with random gap position
  void spawnPipe() {
    double gapCenterY;
    
    if (lastPipeY == 0) {
      // First pipe - place in middle area
      gapCenterY = size.y * 0.4 + random.nextDouble() * (size.y * 0.2);
    } else {
      // Subsequent pipes - keep within reasonable distance from last pipe
      final maxChange = 120.0; // Maximum vertical change between pipes
      final minY = 150.0;
      final maxY = size.y - ground.groundHeight - 150;
      
      // Generate new position within maxChange of last position
      gapCenterY = lastPipeY + (random.nextDouble() * 2 - 1) * maxChange;
      
      // Clamp to valid range
      gapCenterY = gapCenterY.clamp(minY, maxY);
    }
    
    lastPipeY = gapCenterY;
    
    // Vary gap height based on difficulty
    final gapHeight = 180.0 - (score / 10).clamp(0, 40); // Decrease gap as score increases
    
    final pipe = Pipe(
      gapCenterY: gapCenterY,
      gameWidth: size.x,
      speed: pipeSpeed,
      gapHeight: gapHeight,
    );
    pipe.priority = 8; // Render above background but below bird
    add(pipe);
  }
  
  /// Spawns a decorative cloud
  void spawnCloud() {
    final cloudY = 50 + random.nextDouble() * 200;
    final cloudSize = 40 + random.nextDouble() * 40;
    final cloud = Cloud(
      position: Vector2(size.x + 50, cloudY),
      speed: backgroundSpeed * 0.5, // Clouds move slower for parallax effect
      cloudSize: cloudSize,
    );
    cloud.priority = -2; // Render behind everything
    add(cloud);
  }

  /// Checks if bird has passed a pipe to increment score
  void checkScore() {
    for (final component in children) {
      if (component is Pipe && !component.scored) {
        // Check if bird's x position has passed the pipe
        if (bird.position.x > component.position.x + component.pipeWidth) {
          component.scored = true;
          score++;
          combo++;
          
          // Animate score text
          _animateScoreText();
          
          // Show combo every 3 points
          if (combo % 3 == 0) {
            _showCombo();
          }
          
          // Create particle effect at bird position
          _createScoreParticles();
          
          // Play score sound
          try {
            FlameAudio.play('point.mp3', volume: 0.5);
          } catch (e) {
            print('Error playing score sound: $e');
          }
          
          // Increase difficulty every 5 points
          if (score % 5 == 0) {
            _increaseDifficulty();
            _showDifficultyIncrease();
          }
        }
      }
    }
  }
  
  /// Animates the score text with a pop effect
  void _animateScoreText() {
    scoreText.text = score.toString();
    
    // Create a scale animation
    final originalScale = scoreText.scale.clone();
    scoreText.scale = Vector2.all(1.5);
    
    // Return to normal after a short delay
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!isGameOver) {
        scoreText.scale = originalScale;
      }
    });
  }
  
  /// Shows combo text
  void _showCombo() {
    comboText.text = 'x$combo!';
    comboText.scale = Vector2.all(1.0);
    
    // Hide after 1 second
    Future.delayed(const Duration(milliseconds: 1000), () {
      comboText.scale = Vector2.zero();
    });
  }
  
  /// Creates particle effects when scoring
  void _createScoreParticles() {
    final colors = [
      const Color(0xFFFDB931),
      const Color(0xFFFF6B35),
      Colors.white,
      Colors.yellow,
    ];
    
    for (int i = 0; i < 8; i++) {
      final angle = (i / 8) * 3.14159 * 2;
      final velocity = Vector2(
        cos(angle) * 100,
        sin(angle) * 100,
      );
      
      final particle = _ScoreParticle(
        position: bird.position.clone(),
        velocity: velocity,
        color: colors[i % colors.length],
      );
      add(particle);
    }
  }
  
  /// Shows difficulty increase message
  void _showDifficultyIncrease() {
    final difficultyText = TextComponent(
      text: 'SPEED UP!',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.red,
          fontSize: 36,
          fontFamily: '04B_19',
          shadows: [
            Shadow(
              blurRadius: 4,
              color: Colors.black,
              offset: Offset(2, 2),
            ),
          ],
        ),
      ),
      position: Vector2(size.x / 2, size.y / 2),
      anchor: Anchor.center,
      priority: 101,
    );
    
    add(difficultyText);
    
    // Fade out and remove
    Future.delayed(const Duration(milliseconds: 1500), () {
      difficultyText.removeFromParent();
    });
  }
  
  /// Increases game difficulty as score increases
  void _increaseDifficulty() {
    // Increase pipe speed (max 250)
    if (pipeSpeed < 250) {
      pipeSpeed += 10;
      // Update speed for all existing pipes
      for (final component in children) {
        if (component is Pipe) {
          component.speed = pipeSpeed;
        }
      }
    }
    
    // Decrease spawn interval (min 1.2 seconds)
    if (pipeSpawnInterval > 1.2) {
      pipeSpawnInterval -= 0.1;
    }
  }

  /// Handles tap events
  @override
  void onTapDown(TapDownEvent event) {
    if (!hasStarted) {
      // Start the game
      startGame();
    } else if (isGameOver && !isRestarting) {
      // Restart the game (only if not already restarting)
      restartGame();
    } else if (!isGameOver) {
      // Make bird jump with visual feedback
      bird.jump();
      _createJumpParticles();
    }
  }
  
  /// Creates particle effects when bird jumps
  void _createJumpParticles() {
    for (int i = 0; i < 4; i++) {
      final angle = 3.14159 + (random.nextDouble() - 0.5) * 1.5;
      final velocity = Vector2(
        cos(angle) * 80,
        sin(angle) * 80,
      );
      
      final particle = _ScoreParticle(
        position: bird.position.clone(),
        velocity: velocity,
        color: Colors.white.withOpacity(0.6),
        particleSize: 4,
      );
      add(particle);
    }
  }

  /// Starts the game
  void startGame() async {
    hasStarted = true;
    if (getReadyOverlay != null && getReadyOverlay!.isMounted) {
      getReadyOverlay!.removeFromParent();
    }
    bird.startFalling();
    
    // Start random background music (bgm.mp3, bgm2.mp3, or bgm3.mp3)
    if (!isMusicPlaying) {
      try {
        final bgmOptions = ['bgm.mp3', 'bgm2.mp3', 'bgm3.mp3'];
        final selectedBgm = bgmOptions[random.nextInt(bgmOptions.length)];
        await FlameAudio.bgm.play(selectedBgm, volume: 0.5);
        isMusicPlaying = true;
        print('Playing: $selectedBgm');
      } catch (e) {
        print('Error playing music: $e');
      }
    }
  }

  /// Ends the game
  void endGame() async {
    if (isGameOver) return;
    
    isGameOver = true;
    bird.velocity = 0; // Stop bird movement
    combo = 0; // Reset combo
    
    // Screen shake effect
    shakeIntensity = 20;
    
    // Update best score
    if (score > bestScore) {
      bestScore = score;
      await _saveBestScore();
    }
    
    // Stop background music and play game over sound
    FlameAudio.bgm.stop();
    isMusicPlaying = false;
    
    try {
      gameOverAudioPlayer = await FlameAudio.play('gameover.mp3', volume: 0.7);
    } catch (e) {
      print('Error playing game over sound: $e');
    }
    
    // Hide combo text
    comboText.scale = Vector2.zero();
    
    // Show game over UI only if not already showing
    if (gameOverOverlay == null || !gameOverOverlay!.isMounted) {
      await _createGameOverOverlay();
    }
    
    // Stop all pipes
    for (final component in children) {
      if (component is Pipe) {
        component.speed = 0;
      }
    }
  }

  /// Restarts the game
  void restartGame() {
    // Prevent multiple simultaneous restart attempts
    if (isRestarting) return;
    isRestarting = true;
    
    // Perform restart synchronously to avoid race conditions
    _performRestart();
  }
  
  /// Performs the actual restart operations
  void _performRestart() async {
    // Stop game over sound if playing
    if (gameOverAudioPlayer != null) {
      try {
        await gameOverAudioPlayer!.stop();
      } catch (e) {
        print('Error stopping game over sound: $e');
      }
      gameOverAudioPlayer = null;
    }
    
    // Remove game over overlay immediately - multiple approaches for safety
    if (gameOverOverlay != null) {
      try {
        // Remove all children first
        gameOverOverlay!.children.toList().forEach((child) {
          child.removeFromParent();
        });
        // Then remove the overlay itself
        if (gameOverOverlay!.isMounted) {
          gameOverOverlay!.removeFromParent();
        }
      } catch (e) {
        print('Error removing game over overlay: $e');
      }
      gameOverOverlay = null;
    }
    
    // Remove all pipes and clouds
    try {
      children.whereType<Pipe>().toList().forEach((pipe) => pipe.removeFromParent());
      children.whereType<Cloud>().toList().forEach((cloud) => cloud.removeFromParent());
    } catch (e) {
      print('Error removing game objects: $e');
    }
    
    // Reset game state
    score = 0;
    combo = 0;
    isGameOver = false;
    hasStarted = false;
    pipeSpawnTimer = 0;
    cloudSpawnTimer = 0;
    isMusicPlaying = false;
    lastPipeY = 0;
    pipeSpeed = 150.0; // Reset to initial speed
    pipeSpawnInterval = 2.0; // Reset to initial interval
    
    // Reset UI
    scoreText.text = '0';
    scoreText.scale = Vector2.all(1.0);
    comboText.scale = Vector2.zero();
    
    // Reset bird first
    bird.reset();
    
    // Re-add get ready overlay
    try {
      await _createGetReadyOverlay();
    } catch (e) {
      print('Error creating get ready overlay: $e');
    }
    
    // Allow restart again
    isRestarting = false;
  }
  
  @override
  void onRemove() {
    // Stop music and game over sound when game is removed
    FlameAudio.bgm.stop();
    if (gameOverAudioPlayer != null) {
      gameOverAudioPlayer!.stop();
      gameOverAudioPlayer = null;
    }
    super.onRemove();
  }
  
  @override
  void onDetach() {
    // Stop game over sound when game is paused/minimized
    if (gameOverAudioPlayer != null) {
      gameOverAudioPlayer!.stop();
      gameOverAudioPlayer = null;
    }
    super.onDetach();
  }
}


/// Particle component for visual effects
class _ScoreParticle extends PositionComponent {
  final Vector2 velocity;
  final Color color;
  final double particleSize;
  double lifetime = 0;
  final double maxLifetime = 0.8;
  
  _ScoreParticle({
    required Vector2 position,
    required this.velocity,
    required this.color,
    this.particleSize = 6,
  }) : super(position: position, size: Vector2.all(particleSize));
  
  @override
  void update(double dt) {
    super.update(dt);
    
    lifetime += dt;
    
    // Move particle
    position.add(velocity * dt);
    
    // Apply gravity
    velocity.y += 300 * dt;
    
    // Remove when lifetime expires
    if (lifetime >= maxLifetime) {
      removeFromParent();
    }
  }
  
  @override
  void render(Canvas canvas) {
    final opacity = (1 - lifetime / maxLifetime).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.fill;
    
    canvas.drawCircle(
      Offset(particleSize / 2, particleSize / 2),
      particleSize / 2,
      paint,
    );
  }
}
