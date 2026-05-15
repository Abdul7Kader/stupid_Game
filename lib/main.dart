import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'game.dart';
import 'constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(GravitySurfApp(prefs: prefs));
}

class GravitySurfApp extends StatelessWidget {
  final SharedPreferences prefs;
  const GravitySurfApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gravity Surf',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        textTheme: GoogleFonts.orbitronTextTheme(ThemeData.dark().textTheme),
      ),
      home: GameScreen(prefs: prefs),
    );
  }
}

class GameScreen extends StatefulWidget {
  final SharedPreferences prefs;
  const GameScreen({super.key, required this.prefs});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GravitySurfGame game;

  @override
  void initState() {
    super.initState();
    game = GravitySurfGame(prefs: widget.prefs);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameConstants.bgDeep,
      body: Stack(
        children: [
          GestureDetector(
            onHorizontalDragEnd: (details) {
              if (details.primaryVelocity! > 0) {
                game.onSwipe(1);
              } else if (details.primaryVelocity! < 0) {
                game.onSwipe(-1);
              }
            },
            child: GameWidget(
              game: game,
              overlayBuilderMap: {
                'GameOver': (context, game) => GameOverOverlay(game: game as GravitySurfGame),
              },
            ),
          ),
          
          // HUD
          Positioned(
            top: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: StreamBuilder(
                  stream: Stream.periodic(const Duration(milliseconds: 100)),
                  builder: (context, snapshot) {
                    return Text(
                      'SCORE: ${game.score.toInt()}',
                      style: GoogleFonts.orbitron(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: game.primaryColor,
                        shadows: [
                          Shadow(blurRadius: 10, color: game.primaryColor),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GameOverOverlay extends StatelessWidget {
  final GravitySurfGame game;
  const GameOverOverlay({super.key, required this.game});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 300,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: GameConstants.bgDeep.withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.redAccent, width: 2),
          boxShadow: const [
            BoxShadow(color: Colors.redAccent, blurRadius: 20),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CRASHED!',
              style: GoogleFonts.orbitron(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'FINAL SCORE: ${game.score.toInt()}',
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 10),
            Text(
              'HIGHSCORE: ${game.highScore.toInt()}',
              style: const TextStyle(fontSize: 16, color: Colors.yellowAccent),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () => game.reset(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                side: const BorderSide(color: GameConstants.neonCyan, width: 2),
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              child: const Text(
                'NOCHMAL',
                style: TextStyle(color: GameConstants.neonCyan, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
