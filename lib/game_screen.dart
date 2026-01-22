import 'package:flutter/material.dart';
import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';
import 'post_game_screen.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'package:flutter/services.dart';

class GameScreen extends StatefulWidget {
  final List<String> words;
  final String category;

  const GameScreen({super.key, required this.words, required this.category});

  @override
  State<GameScreen> createState() => _GameScreenState();

  Future<void> vibrateCorrect() async {
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(duration: 200);
    }
  }

  Future<void> vibratePass() async {
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(pattern: [0, 100, 100, 100]);
    }
  }

  Future<void> vibrateEnd() async {
    if (await Vibration.hasVibrator()) {
      Vibration.vibrate(pattern: [0, 200, 100, 200, 100, 200]);
    }
  }
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late List<String> words;
  late List<bool> guessedWords;
  late String currentWord;
  int score = 0;
  int index = 0;
  int timeLeft = 90;

  late Timer timer;
  StreamSubscription<GyroscopeEvent>? gyroSub;
  bool canDetect = true;

  static const double tiltThreshold = 2.0;
  static const int cooldownMs = 800;
  DateTime? lastActionTime;
  String? action;

  int preGameCountdown = 3;
  bool started = false;
  bool paused = false;
  bool ended = false;

  final player = AudioPlayer();

  Future<void> playCorrectSound() async {
    await player.play(AssetSource("sounds/correct.wav"));
  }

  Future<void> playPassSound() async {
    await player.play(AssetSource("sounds/pass.wav"));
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
    guessedWords = List.filled(words.length, false);
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.bottom],
    );
    startPreGameCountdown();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (started && ended && paused) {
        _pauseGame();
      }
    }
  }

  void startPreGameCountdown() {
    playCountdown();
    Timer.periodic(const Duration(seconds: 1), (t) {
      if (preGameCountdown > 0) {
        setState(() => preGameCountdown--);
      } else {
        t.cancel();
        if (!mounted) return;
        setState(() {
          preGameCountdown = 0;
          started = true;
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

      if (paused) {
        return;
      }

      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
          if (timeLeft == 3) {
            playCountdown();
          }
        } else {
          t.cancel();
          _endGame();
        }
      });
    });
  }

  void listenToTilt() {
    gyroSub = gyroscopeEvents.listen((GyroscopeEvent event) {
      if (!mounted || !started || ended || paused) return;

      if (lastActionTime != null) {
        final elapsed = DateTime.now()
            .difference(lastActionTime!)
            .inMilliseconds;
        if (elapsed < cooldownMs) {
          return;
        }
      }

      // if (event.x > -tiltThreshold && event.x < tiltThreshold) {
      //   canDetect = true;
      //   setState(() {
      //     action = null;
      //   });
      // }
      // if (!canDetect) return;
      //
      final orientation = MediaQuery.of(context).orientation;
      final tiltValue = orientation == Orientation.portrait
          ? event.x
          : -event.y;

      if (tiltValue > tiltThreshold) {
        markPass();
        showIndicator("pass");
      } else if (tiltValue < -tiltThreshold) {
        markCorrect();
        showIndicator("correct");
      }
    });
  }

  void markCorrect() {
    if (!mounted) return;
    lastActionTime = DateTime.now();
    setState(() {
      score++;
      guessedWords[index] = true;
      nextWord();
    });
    playCorrectSound();
  }

  void markPass() {
    if (!mounted) return;
    lastActionTime = DateTime.now();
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
      guessedWords.addAll(List.filled(widget.words.length, false));
    });
  }

  void showIndicator(String type) {
    if (!mounted) return;
    setState(() {
      action = type;
      // canDetect = false;
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          action = null;
        });
      }
      ;
    });
  }

  @override
  void dispose() {
    timer.cancel();
    gyroSub?.cancel();
    super.dispose();
  }

  void _pauseGame() {
    if (!mounted) return;
    setState(() {
      paused = true;
    });
  }

  void _resumeGame() {
    if (!mounted) return;
    setState(() {
      paused = false;
    });
  }

  void _endGame() {
    if (!mounted || ended) return;

    setState(() => ended = true);

    final wordsPlayed = index < words.length ? index + 1 : words.length;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PostGameScreen(
          score: score,
          category: widget.category,
          words: words.sublist(0, wordsPlayed),
          guessedWord: guessedWords.sublist(0, index + 1),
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
          if (!started)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 20,
                children: [
                  Text(
                    "Get Ready!",
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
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

          if (started && action == null && !paused)
            Center(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 20,
                  children: [
                    Text(
                      "$timeLeft",
                      style: TextStyle(
                        fontSize: 36,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      currentWord,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      "$score",
                      style: TextStyle(
                        fontSize: 24,
                        color: Theme.of(
                          context,
                        ).colorScheme.onPrimaryContainer.withAlpha(128),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (action != null && !paused)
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
          if (paused)
            Container(
              color: Colors.black.withValues(alpha: 0.85),
              child: Center(
                child: Card(
                  margin: const EdgeInsets.all(32),
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 16,
                      children: [
                        const Icon(Icons.pause_circle_outline, size: 32),
                        const Text(
                          "Game Paused",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          // crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.star, size: 28),
                            const SizedBox(width: 4),
                            Text(
                              "$score pts",
                              style: const TextStyle(fontSize: 16),
                            ),

                            const SizedBox(width: 8),

                            const Icon(Icons.timer, size: 28),
                            const SizedBox(width: 4),
                            Text(
                              "$timeLeft s",
                              style: const TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                        TextButton.icon(
                          onPressed: _resumeGame,
                          icon: const Icon(Icons.play_arrow, size: 28),
                          label: const Text(
                            "Resume",
                            style: TextStyle(fontSize: 16),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _endGame,
                          icon: const Icon(Icons.stop, size: 28),
                          label: const Text(
                            "End Game",
                            style: TextStyle(fontSize: 16),
                          ),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: started && !paused
          ? Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const SizedBox(height: 48),
                // FloatingActionButton(
                //   onPressed: _endGame,
                //   backgroundColor: Theme.of(context).colorScheme.surfaceDim,
                //   child: const Icon(Icons.close),
                // ),
                // const SizedBox(height: 16),
                FloatingActionButton(
                  onPressed: _pauseGame,
                  backgroundColor: Theme.of(context).colorScheme.surfaceDim,
                  child: const Icon(Icons.pause),
                ),
              ],
            )
          : null,
    );
  }
}
