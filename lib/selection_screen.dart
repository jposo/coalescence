import 'package:flutter/material.dart';
import 'custom_category_screen.dart';
import 'game_screen.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

class SelectionScreen extends StatefulWidget {
  final ValueChanged<bool> onThemeChanged;
  final bool isDarkMode;
  const SelectionScreen({
    super.key,
    required this.onThemeChanged,
    required this.isDarkMode,
  });

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen> {
  final audioPlayer = AudioPlayer();

  Map<String, List<String>> categories = {};

  String _searchQuery = "";

  Future<void> playBackgroundMusic() async {
    // Load the file from assets
    await audioPlayer.setSource(AssetSource('sounds/background.mp3'));
    // Loop the music forever
    await audioPlayer.setVolume(0.1);
    await audioPlayer.setReleaseMode(ReleaseMode.loop);
    // Start playing
    await audioPlayer.resume();
  }

  @override
  void initState() {
    super.initState();
    // playBackgroundMusic();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    // Set default categories
    String jsonString = await rootBundle.loadString('assets/categories.json');

    if (jsonString.isNotEmpty) {
      Map<String, dynamic> jsonMap = jsonDecode(jsonString);
      jsonMap.forEach((key, value) {
        if (value is List) {
          categories[key] = value.map((e) => e.toString()).toList();
        }
      });
    }
    // Load saved categories
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('categories');
    if (json != null) {
      Map<String, dynamic> savedMap = jsonDecode(json);

      savedMap.forEach((key, value) {
        if (value is List) {
          categories[key] = value.map((e) => e.toString()).toList();
        }
      });
    }
    setState(() {});
  }

  Future<void> _saveCategories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('categories', jsonEncode(categories));
  }

  void addCustomCategory(String name, List<String> words) {
    setState(() {
      categories[name] = words;
    });
    _saveCategories();
  }

  @override
  void dispose() {
    audioPlayer.stop();
    audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = categories.entries.where((entry) {
      return entry.key.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Head2Head"),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: () {
              widget.onThemeChanged(!widget.isDarkMode);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: "Search categories...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final entry = filtered[index];
                return ListTile(
                  title: Text(entry.key),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            GameScreen(words: entry.value, category: entry.key),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CustomCategoryScreen()),
          );

          if (result != null && result is Map<String, dynamic>) {
            addCustomCategory(result['name'], result['words']);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text("Add Category"),
      ),
    );
  }
}
