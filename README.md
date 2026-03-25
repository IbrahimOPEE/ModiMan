# Flappy Bird Game - Flutter & Flame Engine

A complete Flappy Bird-style 2D game built with Flutter and the Flame game engine.

## Features

- **Realistic Physics**: Gravity-based movement with smooth acceleration
- **Tap Controls**: Simple tap-to-jump mechanics
- **Procedural Obstacles**: Randomly generated pipes with varying gap positions
- **Collision Detection**: Accurate hitbox-based collision system
- **Score Tracking**: Points awarded for each pipe passed
- **Game States**: Start screen, gameplay, and game over with restart

## Project Structure

```
lib/
├── main.dart              # App entry point
├── flappy_bird_game.dart  # Main game logic and state management
├── bird.dart              # Bird component with physics
├── pipe.dart              # Pipe obstacles
└── ground.dart            # Ground component
```

## Setup Instructions

### 1. Install Dependencies

Run the following command to install the Flame engine:

```bash
flutter pub get
```

### 2. Run the Game

```bash
flutter run
```

Or select your target device in your IDE and run the project.

## How to Play

1. **Start**: Tap anywhere on the screen to start the game
2. **Jump**: Tap to make the bird jump upward
3. **Avoid**: Navigate through the gaps between pipes
4. **Score**: Earn points by passing through pipes
5. **Restart**: After game over, tap to restart

## Game Mechanics

### Physics Constants
- **Gravity**: 980 pixels/second² (realistic acceleration)
- **Jump Velocity**: -350 pixels/second (upward force)
- **Max Fall Speed**: 500 pixels/second (terminal velocity)
- **Pipe Speed**: 150 pixels/second (constant horizontal movement)

### Collision System
- Circle hitbox for the bird
- Rectangle hitboxes for pipes
- Ground and ceiling boundaries

### Pipe Generation
- Spawns every 2 seconds
- Gap height: 150 pixels
- Random vertical positioning
- Automatic cleanup of off-screen pipes

## Code Highlights

### Clean Architecture
- Separate component classes for each game element
- Clear separation of concerns
- Well-commented code for beginners

### Smooth Gameplay
- Delta time-based updates for consistent frame rates
- Velocity-based bird rotation for visual feedback
- Proper game state management

## Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  flame: ^1.18.0
```

## Customization

You can easily customize the game by modifying constants in each file:

- **Bird physics**: Edit constants in `bird.dart`
- **Pipe properties**: Modify values in `pipe.dart` and `flappy_bird_game.dart`
- **Colors**: Change Paint colors in render methods
- **Difficulty**: Adjust pipe spawn interval and speed

## Requirements

- Flutter SDK 3.9.2 or higher
- Dart 3.0 or higher
- Flame 1.18.0 or higher

## License

This is a learning project. Feel free to use and modify as needed.
