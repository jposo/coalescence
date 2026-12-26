import 'package:flutter/material.dart';
import 'custom_category_screen.dart';
import 'game_screen.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'settings_screen.dart';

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
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(8.0, 8.0, 8.0, 128.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.5,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final entry = filtered[index];
                final isDefault = defaultCategories.contains(entry.key);

                return Card(
                  elevation: 2,
                  child: InkWell(
                    onTap: () => _showCategoryModal(entry.key, entry.value),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 8.0,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  entry.key,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (!isDefault) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.edit,
                                  size: 16,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ],
                            ],
                          ),
                          Text(
                            '${entry.value.length} words',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
