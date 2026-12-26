import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'post_game_screen.dart';

class GameScreen extends StatefulWidget {
  final List<String> words;
  final String category;

  const GameScreen({super.key, required this.words, required this.category});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final List<String> _words = [...widget.words]..shuffle();
  final List<bool> _results = []; // one entry per ANSWERED word
  final _tickPlayer = AudioPlayer();
  final _fxPlayer = AudioPlayer();

  Timer? _timer;
  Timer? _flashTimer;
  StreamSubscription<AccelerometerEvent>? _tiltSub;

  int _countdown = 3;
  int _timeLeft = 90;
  bool _started = false;
  bool _paused = false;
  bool _ended = false;
  bool? _flash; // true = correct, false = pass

  bool _sound = true;
  bool _vibrate = true;
  double _threshold = 7.0; // m/s² on the screen's z axis
  double _z = 0;
  bool _armed = false; // must return to upright before the next tilt

  int get _score => _results.where((r) => r).length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _setUp();
  }

  Future<void> _setUp() async {
    final prefs = await SharedPreferences.getInstance();
    // Let sounds overlap instead of stealing audio focus from each other.
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    if (!mounted) return;
    setState(() {
      _timeLeft = prefs.getInt('roundSeconds') ?? 90;
      _sound = prefs.getBool('sound') ?? true;
      _vibrate = prefs.getBool('vibrate') ?? true;
      _threshold = prefs.getDouble('tiltThreshold') ?? 7.0;
    });
    _play(_tickPlayer, 'countdown');
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void _play(AudioPlayer player, String name) {
    if (_sound) player.play(AssetSource('sounds/$name.wav'));
  }

  Future<void> _buzz(List<int> pattern) async {
    if (_vibrate && await Vibration.hasVibrator()) {
      Vibration.vibrate(pattern: pattern);
    }
  }

  void _onTick() {
    if (!mounted || _paused || _ended) return;
    if (!_started) {
      setState(() {
        if (_countdown > 0) {
          _countdown--;
        } else {
          _started = true;
          _listenToTilt();
        }
      });
      return;
    }
    setState(() => _timeLeft--);
    if (_timeLeft == 3) _play(_tickPlayer, 'countdown');
    if (_timeLeft <= 0) _endGame();
  }

  // Phone on forehead: z is about 0. Screen to floor: z < 0 (correct).
  // Screen to ceiling: z > 0 (pass).
  void _listenToTilt() {
    _tiltSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen((e) {
      _z = _z * 0.6 + e.z * 0.4; // smooth out shakes
      if (_paused || _ended) return;
      if (!_armed) {
        if (_z.abs() < 4 && _flash == null) _armed = true;
      } else if (_z.abs() > _threshold) {
        _answer(_z < 0);
      }
    });
  }

  void _answer(bool correct) {
    _armed = false;
    setState(() {
      _results.add(correct);
      if (_results.length == _words.length) {
        _words.addAll([...widget.words]..shuffle());
      }
      _flash = correct;
    });
    _play(_fxPlayer, correct ? 'correct' : 'pass');
    _buzz(correct ? [0, 200] : [0, 100, 100, 100]);
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _flash = null);
    });
  }

  void _pause() {
    if (_paused || _ended) return;
    if (_tickPlayer.state == PlayerState.playing) _tickPlayer.pause();
    setState(() => _paused = true);
  }

  void _resume() {
    if (_tickPlayer.state == PlayerState.paused) _tickPlayer.resume();
    _armed = false;
    setState(() => _paused = false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _pause();
  }

  void _endGame() {
    if (_ended) return;
    _ended = true;
    if (_paused) _tickPlayer.stop(); // quit early
    _buzz([0, 200, 100, 200, 100, 200]);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PostGameScreen(
          score: _score,
          category: widget.category,
          words: _words.sublist(0, _results.length),
          guessedWord: [..._results],
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _flashTimer?.cancel();
    _tiltSub?.cancel();
    _fxPlayer.dispose();
    // Let the final ticks finish before releasing the player.
    if (_ended && _tickPlayer.state == PlayerState.playing) {
      _tickPlayer.onPlayerComplete.first
          .timeout(const Duration(seconds: 5), onTimeout: () {})
          .whenComplete(_tickPlayer.dispose);
    } else {
      _tickPlayer.dispose();
    }
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Widget _big(String text, double size, Color color) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ink = colors.onPrimaryContainer;
    final List<Widget> content;
    if (_paused) {
      content = [
        _big('Paused', 48, ink),
        _big('$_score pts · ${_timeLeft}s left', 20, ink),
        FilledButton(onPressed: _resume, child: const Text('Resume')),
        TextButton(onPressed: _endGame, child: const Text('End Game')),
      ];
    } else if (!_started) {
      content = [
        _big('Place on forehead', 36, ink),
        _big(_countdown > 0 ? '$_countdown' : 'GO!', 72, ink),
      ];
    } else if (_flash != null) {
      content = [_big(_flash! ? 'Correct!' : 'Pass', 72, Colors.white)];
    } else {
      content = [
        _big('$_timeLeft', 36, ink),
        _big(_words[_results.length], 72, ink),
        _big('$_score', 24, ink),
      ];
    }

    return PopScope(
      canPop: !_started,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      child: Scaffold(
        backgroundColor: _flash == null || _paused
            ? colors.primaryContainer
            : (_flash! ? Colors.green : Colors.red),
        body: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 16,
                  children: content,
                ),
              ),
              if (_started && !_paused)
                Positioned(
                  top: 16,
                  right: 16,
                  child: IconButton.filledTonal(
                    onPressed: _pause,
                    icon: const Icon(Icons.pause),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
