import 'package:flutter/material.dart' hide Text;
import '../../core/i18n/tr_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models.dart';
import '../../data/repository.dart';
import '../../providers.dart';
import '../common/widgets.dart';

const _palette = <int>[
  0xFF16834A, 0xFF43A047, 0xFF7CB342, 0xFFEF6C00, 0xFFFB8C00, 0xFFE53935,
  0xFF8E24AA, 0xFF3949AB, 0xFF1E88E5, 0xFF00ACC1, 0xFF6D4C41, 0xFF757575,
];

Future<void> showCategoryDialog(BuildContext context, {Category? category}) async {
  final name = TextEditingController(text: category?.name ?? '');
  String type = category?.type ?? 'expense';
  int color = category?.color ?? _palette.first;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: Text(category == null ? 'નવી કેટેગરી' : 'કેટેગરી સુધારો'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(label: Text('નામ'), border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              DropField<String>(
                label: 'પ્રકાર',
                value: type,
                items: const {'expense': 'ખર્ચ', 'income': 'આવક'},
                onChanged: (v) => setS(() => type = v),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final col in _palette)
                    GestureDetector(
                      onTap: () => setS(() => color = col),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Color(col),
                          shape: BoxShape.circle,
                          border: color == col ? Border.all(width: 3, color: Colors.black) : null,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('રદ')),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              await Repo.i.saveCategory(
                id: category?.id,
                name: name.text.trim(),
                type: type,
                color: color,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('સાચવો'),
          ),
        ],
      ),
    ),
  );
}

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  Widget _tile(BuildContext context, Category c) => ListTile(
        onTap: () => showCategoryDialog(context, category: c),
        leading: CircleAvatar(radius: 12, backgroundColor: Color(c.color)),
        title: Text(c.name),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (await confirm(context, '${c.name}: કેટેગરી કાઢી નાખવી?')) {
              await Repo.i.remove('categories', c.id);
            }
          },
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).valueOrNull ?? <Category>[];
    return Scaffold(
      appBar: AppBar(title: const Text('કેટેગરી')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCategoryDialog(context),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 90),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text('ખર્ચ', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          for (final c in cats.where((c) => c.type == 'expense')) _tile(context, c),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('આવક', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          for (final c in cats.where((c) => c.type == 'income')) _tile(context, c),
        ],
      ),
    );
  }
}
