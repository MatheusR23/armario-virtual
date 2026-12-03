import 'package:flutter/material.dart';

import 'catalog.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

/// Listas editáveis em Configurações: cores, tipos, tags e ocasiões.
enum ListKind { cores, tipos, tags, ocasioes }

const Map<ListKind, String> kListTitles = {
  ListKind.cores: 'Cores',
  ListKind.tipos: 'Tipos',
  ListKind.tags: 'Tags',
  ListKind.ocasioes: 'Ocasiões',
};

const Map<ListKind, IconData> kListIcons = {
  ListKind.cores: Icons.palette_outlined,
  ListKind.tipos: Icons.checkroom_outlined,
  ListKind.tags: Icons.sell_outlined,
  ListKind.ocasioes: Icons.event_outlined,
};

Future<void> showListEditor(BuildContext context, ListKind kind) =>
    showAppSheet(context, (_) => ListEditorSheet(kind: kind));

class ListEditorSheet extends StatelessWidget {
  final ListKind kind;
  const ListEditorSheet({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final rows = <Widget>[];
        switch (kind) {
          case ListKind.cores:
            for (final c in store.allColors) {
              rows.add(_row(
                context,
                leading: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Color(c.hex),
                    shape: BoxShape.circle,
                    border: Border.all(color: C.border),
                  ),
                ),
                title: c.name,
                uses: store.colorUses(c),
                onEdit: () => _editColor(context, c),
                onDelete: () => _confirmDelete(context, c.name, store.colorUses(c), 'peças e looks', () => store.deleteColor(c)),
              ));
            }
          case ListKind.tipos:
            for (final cat in kCats.keys) {
              final types = store.allTypes.where((t) => t.cat == cat).toList();
              if (types.isEmpty) continue;
              rows.add(Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Text(kCats[cat]!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.text2)),
              ));
              for (final t in types) {
                rows.add(_row(
                  context,
                  title: t.name,
                  uses: store.typeUses(t.id),
                  onEdit: () => _editType(context, t),
                  onDelete: () {
                    final n = store.typeUses(t.id);
                    if (n > 0) {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('${t.name} está em uso'),
                          content: Text(store.deleteType(t.id) ?? ''),
                          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendi'))],
                        ),
                      );
                    } else {
                      _confirmDelete(context, t.name, 0, '', () => store.deleteType(t.id));
                    }
                  },
                ));
              }
            }
          case ListKind.tags:
            for (final t in store.tagList) {
              rows.add(_row(
                context,
                title: '#$t',
                uses: store.tagUses(t),
                onEdit: () => _editText(context, 'Editar tag', 'Tag', t, (v) => store.renameTag(t, v)),
                onDelete: () => _confirmDelete(context, '#$t', store.tagUses(t), 'peças', () => store.deleteTag(t)),
              ));
            }
          case ListKind.ocasioes:
            for (final o in store.occasions) {
              rows.add(_row(
                context,
                title: o,
                uses: store.occasionUses(o),
                onEdit: () => _editText(context, 'Editar ocasião', 'Ocasião', o, (v) => store.renameOccasion(o, v)),
                onDelete: () => _confirmDelete(context, o, store.occasionUses(o), 'looks', () => store.deleteOccasion(o)),
              ));
            }
        }
        return SheetFrame(
          title: kListTitles[kind]!,
          child: rows.isEmpty
              ? EmptyState(icon: kListIcons[kind]!, text: 'Nada por aqui.')
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
        );
      },
    );
  }

  Widget _row(
    BuildContext context, {
    Widget? leading,
    required String title,
    required int uses,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: leading,
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(uses == 0 ? 'Sem uso' : 'Em ${uses == 1 ? '1 item' : '$uses itens'}',
          style: const TextStyle(fontSize: 12, color: C.text2)),
      onTap: onEdit,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(tooltip: 'Editar $title', onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
          IconButton(
            tooltip: 'Apagar $title',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, color: C.danger),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, String name, int uses, String where, VoidCallback run) async {
    final ok = await confirmDialog(
      context,
      title: 'Apagar $name?',
      text: uses == 0 ? 'Sai da lista.' : 'Sai da lista e de ${uses == 1 ? '1 item' : '$uses itens'} ($where).',
      confirmLabel: 'Apagar',
      danger: true,
    );
    if (ok) run();
  }

  Future<void> _editText(
      BuildContext context, String title, String label, String initial, String? Function(String) save) {
    final ctrl = TextEditingController(text: initial);
    String? error;
    return showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            decoration: InputDecoration(labelText: label, errorText: error),
            onChanged: (_) {
              if (error != null) setD(() => error = null);
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final err = save(ctrl.text);
                if (err != null) {
                  setD(() => error = err);
                } else {
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editType(BuildContext context, PieceType t) {
    final ctrl = TextEditingController(text: t.name);
    var cat = t.cat;
    String? error;
    return showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Editar tipo'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  decoration: InputDecoration(labelText: 'Nome', errorText: error),
                  onChanged: (_) {
                    if (error != null) setD(() => error = null);
                  },
                ),
                const SizedBox(height: 16),
                const SectionLabel('Parte'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in kCats.entries)
                      Pill(label: e.value, selected: cat == e.key, onTap: () => setD(() => cat = e.key)),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final err = store.editType(t.id, ctrl.text, cat);
                if (err != null) {
                  setD(() => error = err);
                } else {
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editColor(BuildContext context, ColorTag c) {
    final ctrl = TextEditingController(text: c.name);
    var hex = c.hex;
    String? error;
    return showAppSheet(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SheetFrame(
          title: 'Editar cor',
          footer: FilledButton(
            onPressed: () {
              final err = store.editColor(c, ctrl.text, hex);
              if (err != null) {
                setS(() => error = err);
              } else {
                Navigator.pop(ctx);
              }
            },
            child: const Text('Salvar'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HsvColorPicker(value: hex, onChanged: (v) => setS(() => hex = v)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                decoration: InputDecoration(labelText: 'Nome da cor', errorText: error),
                onChanged: (_) {
                  if (error != null) setS(() => error = null);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
