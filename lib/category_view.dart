import 'package:flutter/material.dart';

class CategoryView extends StatelessWidget {
  final List<MapEntry<String, List<String>>> entries;
  final Set<String> defaults;
  final bool isGrid;
  final void Function(String name, List<String> words) onTap;

  const CategoryView({
    super.key,
    required this.entries,
    required this.defaults,
    required this.isGrid,
    required this.onTap,
  });

  // Bottom space keeps the last item clear of the Add button.
  static const _padding = EdgeInsets.fromLTRB(8, 0, 8, 96);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!isGrid) {
      return ListView.builder(
        padding: _padding,
        itemCount: entries.length,
        itemBuilder: (context, i) {
          final e = entries[i];
          return ListTile(
            dense: true,
            title: Text(e.key, style: theme.textTheme.titleMedium),
            subtitle: Text('${e.value.length} words'),
            trailing: Icon(
              defaults.contains(e.key) ? Icons.chevron_right : Icons.edit,
              size: 18,
            ),
            onTap: () => onTap(e.key, e.value),
          );
        },
      );
    }

    return GridView.builder(
      padding: _padding,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisExtent: 88,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final e = entries[i];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onTap(e.key, e.value),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    e.key,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    '${e.value.length} words'
                    '${defaults.contains(e.key) ? '' : ' · custom'}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
