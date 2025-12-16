import 'package:flutter/material.dart';

class PostGameScreen extends StatelessWidget {
  final int score;
  final String category;
  final List<String> words;
  final List<bool> guessedWord;

  const PostGameScreen({
    super.key,
    required this.score,
    required this.category,
    required this.words,
    required this.guessedWord,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Game Over"),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text("Your Score", style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              "$score",
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Category: $category",
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Expanded(
              child: words.isEmpty
                  ? const Center(child: Text("No words played"))
                  : ListView.separated(
                      itemCount: words.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, thickness: 0.5),
                      itemBuilder: (context, index) {
                        final correct = guessedWord[index];
                        return ListTile(
                          leading: Icon(
                            correct ? Icons.check_circle : Icons.cancel,
                            color: correct
                                ? Colors.green
                                : Theme.of(context).colorScheme.error,
                          ),
                          title: Text(
                            words[index],
                            style: TextStyle(
                              color: correct
                                  ? null
                                  : Theme.of(context).textTheme.bodyLarge?.color
                                        ?.withValues(alpha: 0.5),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.popUntil(context, (route) => route.isFirst);
        },
        icon: const Icon(Icons.replay),
        label: const Text("Return to Menu"),
      ),
    );
  }
}
