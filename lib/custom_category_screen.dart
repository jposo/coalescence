import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'gemini_service.dart';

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

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _generateWithGemini() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return _message('Please enter a category name first');
    setState(() => _isGenerating = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getString('apiKey') ?? '';
      if (key.isEmpty) return _message('Set your API key in Settings');
      final saved = prefs.getString('model') ?? '';
      final words = await generateWords(
        name,
        key,
        saved.isEmpty ? defaultModel : saved,
      );
      if (!mounted) return;
      final seen = _words.map((w) => w.toLowerCase()).toSet();
      final fresh = words.where((w) => seen.add(w.toLowerCase())).toList();
      setState(() => _words.addAll(fresh));
      _message('Added ${fresh.length} words');
    } catch (e) {
      _message('$e');
    } finally {
      if (mounted) setState(() => _isGenerating = false);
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
    if (!_formKey.currentState!.validate()) return;
    if (_words.length < 10) return _message('Please add at least 10 words');
    Navigator.pop(context, {
      "name": _nameController.text.trim(),
      "words": _words,
    });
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
