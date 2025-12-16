import 'package:flutter/material.dart';
import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';
import 'post_game_screen.dart';
import 'package:audioplayers/audioplayers.dart';

class GameScreen extends StatefulWidget {
  final List<String> words;
  final String category;

  const GameScreen({super.key, required this.words, required this.category});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late List<String> words;
  late List<bool> guessedWord;
  late String currentWord;
  int score = 0;
  int index = 0;
  int timeLeft = 60;

  late Timer timer;
  StreamSubscription<AccelerometerEvent>? accelSub;
  bool canDetect = true;
  String? action;

  int preGameCountdown = 3;
  bool gameStarted = false;
  bool gameEnded = false;

  final player = AudioPlayer();

  Future<void> playCorrectSound() async {
    await player.play(AssetSource("sounds/correct.wav"));
  }

  Future<void> playPassSound() async {
    await player.play(AssetSource("sounds/pass.wav"));
  }

  Future<void> playCountdownBeep() async {
    await player.play(AssetSource("sounds/beep.wav"));
  }

  Future<void> playGo() async {
    await player.play(AssetSource("sounds/go.wav"));
  }

  Future<void> playCountdown() async {
    await player.play(AssetSource("sounds/countdown.wav"));
  }

  @override
  void initState() {
    super.initState();
    words = [...widget.words];
    words.shuffle();
    currentWord = words[index];
    guessedWord = List.filled(words.length, false);
    startPreGameCountdown();
  }

  void startPreGameCountdown() {
    playCountdown();
    Timer.periodic(const Duration(seconds: 1), (t) {
      if (preGameCountdown > 0) {
        // playCountdownBeep();
        setState(() => preGameCountdown--);
      } else {
        // playGo();
        t.cancel();
        if (!mounted) return;
        setState(() {
          preGameCountdown = 0;
          gameStarted = true;
        });
        startTimer();
        listenToTilt();
      }
    });
  }

  void startTimer() {
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
        } else {
          t.cancel();
          _endGame();
        }
      });
    });
  }

  void listenToTilt() {
    accelSub = accelerometerEvents.listen((AccelerometerEvent event) {
      if (!mounted || !gameStarted) return;

      if (event.z > -3 && event.z < 3) {
        canDetect = true;
        setState(() {
          action = null;
        });
      }
      if (!canDetect) return;

      // print(event);
      if (event.z > 7) {
        markCorrect();
        showIndicator("correct");
      } else if (event.z < -7) {
        markPass();
        showIndicator("pass");
      }
    });
  }

  void markCorrect() {
    if (!mounted) return;
    setState(() {
      score++;
      guessedWord[index] = true;
      nextWord();
    });
    playCorrectSound();
  }

  void markPass() {
    if (!mounted) return;
    setState(() {
      nextWord();
    });
    playPassSound();
  }

  void nextWord() {
    if (!mounted) return;
    index++;
    if (index >= words.length) {
      expandArray();
    }
    setState(() {
      currentWord = words[index];
    });
  }

  void expandArray() {
    setState(() {
      words.addAll([...widget.words]);
      guessedWord.addAll(List.filled(widget.words.length, false));
    });
  }

  void showIndicator(String type) {
    if (!mounted) return;
    setState(() {
      action = type;
      canDetect = false;
    });
  }

  @override
  void dispose() {
    timer.cancel();
    accelSub?.cancel();
    super.dispose();
  }

  void _endGame() {
    if (!mounted || gameEnded) return;

    setState(() => gameEnded = true);

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PostGameScreen(
          score: score,
          category: widget.category,
          words: words.sublist(0, index + 1),
          guessedWord: guessedWord.sublist(0, index + 1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      body: Stack(
        children: [
          if (!gameStarted)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Get Ready!",
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    preGameCountdown > 0 ? "$preGameCountdown" : "GO!",
                    style: TextStyle(
                      fontSize: 72,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),

          if (gameStarted && action == null)
            Center(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "$timeLeft",
                      style: TextStyle(
                        fontSize: 36,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      currentWord,
                      style: TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (action != null)
            Container(
              color: action == "correct"
                  ? Colors.green.withValues(alpha: 0.8)
                  : Colors.red.withValues(alpha: 0.8),
              child: Center(
                child: Text(
                  action == "correct" ? "Correct!" : "Pass",
                  style: const TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: gameStarted
          ? FloatingActionButton(
              onPressed: _endGame,
              backgroundColor: Theme.of(context).colorScheme.surfaceDim,
              child: const Icon(Icons.close),
            )
          : null,
      // floatingActionButtonLocation: FloatingActionButtonLocation.startTop,
    );
  }
}
