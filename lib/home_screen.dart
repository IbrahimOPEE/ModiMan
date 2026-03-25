import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'package:url_launcher/url_launcher.dart';
import 'flappy_bird_game.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _buttonController;
  late AnimationController _floatController;
  late Animation<double> _logoAnimation;
  late Animation<double> _buttonAnimation;
  late Animation<double> _floatAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _buttonController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _floatController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);
    
    _logoAnimation = CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    );
    
    _buttonAnimation = CurvedAnimation(
      parent: _buttonController,
      curve: Curves.easeInOut,
    );
    
    _floatAnimation = Tween<double>(
      begin: -15.0,
      end: 15.0,
    ).animate(CurvedAnimation(
      parent: _floatController,
      curve: Curves.easeInOut,
    ));
    
    _logoController.forward();
    Future.delayed(const Duration(milliseconds: 500), () {
      _buttonController.forward();
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _buttonController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _startGame() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          body: SafeArea(
            child: GameWidget(
              game: FlappyBirdGame(),
              errorBuilder: (context, error) {
                print('Game error: $error');
                return Container(
                  color: const Color(0xFF0099CC),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Error loading game',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontFamily: '04B_19',
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          error.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (context) => const HomeScreen(),
                              ),
                            );
                          },
                          child: const Text('Back to Home'),
                        ),
                      ],
                    ),
                  ),
                );
              },
              loadingBuilder: (context) {
                return Container(
                  color: const Color(0xFF0099CC),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: const Color(0xFF0099CC),
        child: Stack(
          children: [
            // Background image positioned at bottom (above ground)
            Positioned(
              bottom: 80,
              left: 0,
              right: 0,
              child: Image.asset(
                'assets/images/bg.jpg',
                fit: BoxFit.fitWidth,
                alignment: Alignment.bottomCenter,
              ),
            ),
            // Ground at the bottom
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.brown.shade600,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: 10,
                    color: Colors.green.shade700,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 1),
                    
                    // Animated Logo with floating effect
                    AnimatedBuilder(
                      animation: _floatAnimation,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(0, _floatAnimation.value),
                          child: ScaleTransition(
                            scale: _logoAnimation,
                            child: Image.asset(
                              'assets/images/logo.png',
                              width: 350,
                              height: 350,
                            ),
                          ),
                        );
                      },
                    ),
                    
                    const Spacer(flex: 2),
                    
                    // Start Button
                    SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 1),
                        end: Offset.zero,
                      ).animate(_buttonAnimation),
                      child: _buildStartButton(),
                    ),
                    
                    const Spacer(flex: 2),
                  ],
                ),
              ),
            ),
            // Credits button in top right corner
            Positioned(
              top: 16,
              right: 24,
              child: SafeArea(
                child: GestureDetector(
                  onTap: _showCreditsDialog,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: const Text(
                      'i',
                      style: TextStyle(
                        fontFamily: '04B_19',
                        fontSize: 32,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            blurRadius: 4,
                            color: Colors.black,
                            offset: Offset(2, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartButton() {
    return GestureDetector(
      onTapDown: (_) {
        setState(() {
          _isPressed = true;
        });
      },
      onTapUp: (_) {
        setState(() {
          _isPressed = false;
        });
        Future.delayed(const Duration(milliseconds: 100), () {
          _startGame();
        });
      },
      onTapCancel: () {
        setState(() {
          _isPressed = false;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        margin: EdgeInsets.only(top: _isPressed ? 4 : 0),
        width: 280,
        height: 80,
        decoration: BoxDecoration(
          color: const Color(0xFF5C4033), // Brown outer border
          borderRadius: BorderRadius.circular(8),
          boxShadow: _isPressed
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        padding: const EdgeInsets.all(6),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white, // White inner border
            borderRadius: BorderRadius.circular(4),
          ),
          padding: const EdgeInsets.all(4),
          child: Container(
            decoration: BoxDecoration(
              color: _isPressed 
                  ? const Color(0xFFE55A2B) // Darker orange when pressed
                  : const Color(0xFFFF6B35), // Orange background
              borderRadius: BorderRadius.circular(2),
            ),
            child: Center(
              child: Text(
                'START',
                style: const TextStyle(
                  fontSize: 36,
                  fontFamily: '04B_19',
                  color: Colors.white,
                  letterSpacing: 4,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButton(String text, Color color, VoidCallback onPressed) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 200,
        height: 60,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 24,
              fontFamily: '04B_19',
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.black87,
        title: const Text(
          'About ModiMan',
          style: TextStyle(
            fontFamily: '04B_19',
            color: Colors.white,
          ),
        ),
        content: const Text(
          'A Flappy Bird style game.\n\nTap to fly and avoid obstacles!',
          style: TextStyle(
            fontFamily: '04B_19',
            color: Colors.white,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'OK',
              style: TextStyle(
                fontFamily: '04B_19',
                color: Colors.green,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCreditsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFFE8D4A0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: Colors.brown.shade800,
            width: 4,
          ),
        ),
        title: Text(
          'Credits',
          style: TextStyle(
            fontFamily: '04B_19',
            fontSize: 32,
            color: Colors.brown.shade800,
          ),
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Made by',
              style: TextStyle(
                fontFamily: '04B_19',
                fontSize: 18,
                color: Colors.brown.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ibrahim',
              style: TextStyle(
                fontFamily: '04B_19',
                fontSize: 28,
                color: Colors.brown.shade900,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () async {
                // Close dialog first
                Navigator.pop(context);
                // Small delay to ensure dialog is closed
                await Future.delayed(const Duration(milliseconds: 100));
                // Then open Instagram link
                _launchURL('https://www.instagram.com/_ibrahimope_/');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0099CC),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: Colors.white,
                    width: 2,
                  ),
                ),
                child: const Text(
                  'Instagram',
                  style: TextStyle(
                    fontFamily: '04B_19',
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '@_ibrahimope_',
              style: TextStyle(
                fontFamily: '04B_19',
                fontSize: 14,
                color: Colors.brown.shade600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Close',
              style: TextStyle(
                fontFamily: '04B_19',
                fontSize: 20,
                color: Colors.brown.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        print('Could not launch $url');
      }
    } catch (e) {
      print('Error opening URL: $e');
    }
  }
}
