import 'package:flutter/material.dart';
import 'custom_category_screen.dart';
import 'game_screen.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'settings_screen.dart';
import 'category_view.dart';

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
  Map<String, List<String>> categories = {};
  Set<String> defaultCategories = {}; // Track which are from JSON

  String _searchQuery = "";
  bool _isGrid = true;

  @override
  void initState() {
    super.initState();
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
          defaultCategories.add(key); // Mark as default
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
    _isGrid = prefs.getBool('gridView') ?? true;
    setState(() {});
  }

  Future<void> _saveCategories() async {
    final prefs = await SharedPreferences.getInstance();
    // Only save custom categories (not default ones)
    final customCategories = Map.fromEntries(
      categories.entries.where((e) => !defaultCategories.contains(e.key)),
    );
    await prefs.setString('categories', jsonEncode(customCategories));
  }

  void addCustomCategory(String name, List<String> words) {
    var unique = name;
    for (var i = 2; categories.containsKey(unique); i++) {
      unique = '$name ($i)';
    }
    setState(() => categories[unique] = words);
    _saveCategories();
  }

  void updateCategory(String oldName, String newName, List<String> words) {
    setState(() {
      if (oldName != newName) {
        categories.remove(oldName);
        defaultCategories.remove(oldName);
      }
      categories[newName] = words;
    });
    _saveCategories();
  }

  void deleteCategory(String name) {
    setState(() {
      categories.remove(name);
      defaultCategories.remove(name);
    });
    _saveCategories();
  }

  void _showCategoryModal(String categoryName, List<String> words) {
    final isDefault = defaultCategories.contains(categoryName);

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.play_arrow),
              title: const Text('Play'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        GameScreen(words: words, category: categoryName),
                  ),
                );
              },
            ),
            if (!isDefault) ...[
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit'),
                onTap: () async {
                  Navigator.pop(context);
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CustomCategoryScreen(
                        initialName: categoryName,
                        initialWords: words,
                      ),
                    ),
                  );
                  if (result != null && result is Map<String, dynamic>) {
                    updateCategory(
                      categoryName,
                      result['name'],
                      result['words'],
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Delete',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showDeleteConfirmation(categoryName);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(String categoryName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text('Are you sure you want to delete "$categoryName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              deleteCategory(categoryName);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = categories.entries.where((entry) {
      return entry.key.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Coalescence"),
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(_isGrid ? Icons.view_list : Icons.grid_view),
            tooltip: _isGrid ? 'List view' : 'Grid view',
            onPressed: () async {
              setState(() => _isGrid = !_isGrid);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('gridView', _isGrid);
            },
          ),
          IconButton(
            icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: () {
              widget.onThemeChanged(!widget.isDarkMode);
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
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
            child: CategoryView(
              entries: filtered,
              defaults: defaultCategories,
              isGrid: _isGrid,
              onTap: _showCategoryModal,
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
