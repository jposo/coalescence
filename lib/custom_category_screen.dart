import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CustomCategoryScreen extends StatefulWidget {
  final String? initialName;
  final List<String>? initialWords;

  const CustomCategoryScreen({super.key, this.initialName, this.initialWords});

  @override
  State<CustomCategoryScreen> createState() => _CustomCategoryScreenState();
}

class _CustomCategoryScreenState extends State<CustomCategoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _wordController = TextEditingController();
  List<String> _words = [];
  bool _isGenerating = false;

  bool get isEditing => widget.initialName != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text = widget.initialName!;
      _words = List.from(widget.initialWords!);
    }
  }

  Future<void> _generateWithGemini() async {
    final categoryName = _nameController.text.trim();
    if (categoryName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a category name first')),
      );
      return;
    }

    String? apiKey;
    try {
      final prefs = await SharedPreferences.getInstance();
      apiKey = prefs.getString('apiKey');

      if (apiKey == null || apiKey.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Please set your API key in the settings to use Gemini',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to load API key')));
      }
      return;
    }

    if (apiKey == null || apiKey.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('API key not set. Please set it in the settings.'),
          ),
        );
      }
      return;
    }

    setState(() => _isGenerating = true);

    try {
      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent',
        ),
        headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': categoryName},
              ],
            },
          ],
          'system_instruction': {
            'parts': [
              {
                'text':
                    'Your only task is to generate words or phrases based on a prompt or word/phrase you are given. Your target item count is 50. If you can generate more, do so. If there are less than 50 words or phrases for the given category, generate as many as you can. These will be used in a charades/heads-up style game. You will return ONLY a JSON array of strings, no other text. Example input: "animals"; example output: ["lion", "tiger", "elephant"]',
              },
            ],
          },
          'generationConfig': {
            'temperature': 0.9,
            'response_mime_type': 'application/json',
            'response_schema': {
              'type': 'object',
              'properties': {
                'colors': {
                  'type': 'array',
                  'items': {'type': 'string'},
                },
              },
            },
          },
        }),
      );

      print("statusCode: ${response.statusCode}\nbody: ${response.body}");
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates'][0]['content']['parts'][0]['text'];
        print("Generated Text: $text");

        final jsonMatch = RegExp(r'\[.*?\]', dotAll: true).firstMatch(text);
        if (jsonMatch != null) {
          final json = jsonDecode(jsonMatch.group(0)!);
          final generatedWords = (json as List)
              .map((e) => e.toString().trim())
              .where((w) => w.isNotEmpty)
              .toList();

          setState(() {
            _words.addAll(generatedWords);
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Added ${generatedWords.length} words from Gemini',
                ),
              ),
            );
          } else {
            throw Exception("Could not parse words from response");
          }
        } else {
          throw Exception("API Error: ${response.statusCode}");
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      setState(() => _isGenerating = false);
    }
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt'],
    );

    if (result != null) {
      final file = File(result.files.single.path!);
      final content = await file.readAsString();
      final words = content
          .split(RegExp(r'[\n,]'))
          .map((w) => w.trim())
          .where((w) => w.isNotEmpty)
          .toList();

      setState(() {
        _words.addAll(words);
      });
    }
  }

  void _addWord() {
    if (_wordController.text.trim().isNotEmpty) {
      setState(() {
        _words.add(_wordController.text.trim());
        _wordController.clear();
      });
    }
  }

  void _saveCategory() {
    if (_formKey.currentState!.validate() && _words.isNotEmpty) {
      Navigator.pop(context, {
        "name": _nameController.text.trim(),
        "words": _words,
      });
    } else if (_words.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least 10 words')),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _wordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? "Edit Category" : "Create Custom Category"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            spacing: 8.0,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8.0,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: "Category Name (or Prompt)",
                          border: OutlineInputBorder(),
                          hintText: "e.g., Famous Movies, Animals, Countries.",
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? "Enter a name"
                            : null,
                      ),
                    ),
                    FilledButton(
                      onPressed: _isGenerating ? null : _generateWithGemini,
                      style: ButtonStyle(
                        shape: WidgetStateProperty.all<RoundedRectangleBorder>(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                        ),
                      ),
                      child: _isGenerating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.auto_awesome),
                    ),
                  ],
                ),
              ),
              TextField(
                controller: _wordController,
                decoration: const InputDecoration(
                  labelText: "Enter a Word",
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _addWord(),
              ),
              Row(
                spacing: 8.0,
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _addWord,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Word'),
                      style: ButtonStyle(
                        shape: WidgetStateProperty.all<RoundedRectangleBorder>(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _pickFile,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Upload File'),
                      style: ButtonStyle(
                        shape: WidgetStateProperty.all<RoundedRectangleBorder>(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Words (${_words.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (_words.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Clear All Words'),
                            content: const Text(
                              'Are you sure you want to remove all words?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  setState(() => _words.clear());
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.clear_all, size: 18),
                      label: const Text('Clear All'),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                    ),
                ],
              ),
              Expanded(
                child: _words.isEmpty
                    ? Center(
                        child: Column(
                          spacing: 8.0,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.list_alt,
                              size: 64,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant.withAlpha(128),
                            ),
                            Text(
                              "No words added yet",
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                            Text(
                              "Use Gemini, add words manually or import from a file",
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: _words.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, thickness: 0.5),
                        itemBuilder: (context, index) => ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onPrimaryContainer,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          title: Text(_words[index]),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            color: Colors.red,
                            onPressed: () {
                              setState(() => _words.removeAt(index));
                            },
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveCategory,
        icon: const Icon(Icons.save),
        label: Text(isEditing ? "Update Category" : "Save Category"),
      ),
    );
  }
}
