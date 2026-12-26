import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'gemini_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _key = TextEditingController();
  final _model = TextEditingController();
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      _key.text = p.getString('apiKey') ?? '';
      _model.text = p.getString('model') ?? defaultModel;
      setState(() => _prefs = p);
    });
  }

  @override
  void dispose() {
    _key.dispose();
    _model.dispose();
    super.dispose();
  }

  Widget _toggle(String title, String key) => SwitchListTile(
    title: Text(title),
    value: _prefs!.getBool(key) ?? true,
    onChanged: (v) => setState(() => _prefs!.setBool(key, v)),
  );

  @override
  Widget build(BuildContext context) {
    final p = _prefs;
    if (p == null) return const Scaffold();
    final seconds = p.getInt('roundSeconds') ?? 90;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Round length: $seconds seconds'),
          Slider(
            min: 30,
            max: 300,
            divisions: 18,
            value: seconds.toDouble(),
            label: '$seconds s',
            onChanged: (v) =>
                setState(() => p.setInt('roundSeconds', v.round())),
          ),
          const Text('Tilt sensitivity'),
          const SizedBox(height: 8),
          SegmentedButton<double>(
            segments: const [
              ButtonSegment(value: 8.0, label: Text('Low')),
              ButtonSegment(value: 7.0, label: Text('Medium')),
              ButtonSegment(value: 5.5, label: Text('High')),
            ],
            selected: {p.getDouble('tiltThreshold') ?? 7.0},
            onSelectionChanged: (s) =>
                setState(() => p.setDouble('tiltThreshold', s.first)),
          ),
          _toggle('Sound', 'sound'),
          _toggle('Vibration', 'vibrate'),
          const SizedBox(height: 16),
          TextField(
            controller: _key,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Gemini API Key',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => p.setString('apiKey', v.trim()),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _model,
            decoration: const InputDecoration(
              labelText: 'Gemini model',
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => p.setString('model', v.trim()),
          ),
        ],
      ),
    );
  }
}
