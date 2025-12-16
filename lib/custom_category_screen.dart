import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

class CustomCategoryScreen extends StatefulWidget {
  const CustomCategoryScreen({super.key});

  @override
  State<CustomCategoryScreen> createState() => _CustomCategoryScreenState();
}

class _CustomCategoryScreenState extends State<CustomCategoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _wordController = TextEditingController();

  List<String> _words = [];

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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Custom Category")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Category Name"),
                validator: (value) => value == null || value.trim().isEmpty
                    ? "Enter a name"
                    : null,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _wordController,
                      decoration: const InputDecoration(labelText: "Add Word"),
                      onSubmitted: (_) => _addWord(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addWord,
                    child: const Icon(Icons.add),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _pickFile,
                    child: const Icon(Icons.upload_file),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _words.isEmpty
                    ? const Center(child: Text("No words added yet"))
                    : ListView.separated(
                        itemCount: _words.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, thickness: 0.5),
                        itemBuilder: (context, index) => ListTile(
                          title: Text(_words[index]),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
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
        label: const Text("Save Category"),
      ),
    );
  }
}
