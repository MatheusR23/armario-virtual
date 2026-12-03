import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'catalog.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

// ============================================================== Pilha
Future<void> showPilha(BuildContext context) => showAppSheet(context, (_) => const PilhaSheet());

class PilhaSheet extends StatefulWidget {
  const PilhaSheet({super.key});
  @override
  State<PilhaSheet> createState() => _PilhaSheetState();
}

class _PilhaSheetState extends State<PilhaSheet> {
  int _version = 0;
  String _mode = 'uma';

  /// Peças puladas (deslizar para baixo): vão para o fim da fila.
  final List<String> _skipped = [];

  List<Piece> _ordered() {
    final list = store.pilha;
    _skipped.removeWhere((id) => !list.any((p) => p.id == id));
    final first = list.where((p) => !_skipped.contains(p.id)).toList();
    final later = [for (final id in _skipped) list.firstWhere((p) => p.id == id)];
    return [...first, ...later];
  }

  void _skip(Piece p) => setState(() {
        _skipped.remove(p.id);
        _skipped.add(p.id);
        _version++;
      });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = _ordered();
        if (list.isEmpty) {
          return SheetFrame(
            title: 'Pilha',
            child: Column(
              children: [
                const EmptyState(icon: Icons.layers_outlined, text: 'Nada em uso.'),
                if (store.undo != null)
                  TextButton.icon(
                    onPressed: store.doUndo,
                    icon: const Icon(Icons.undo_rounded),
                    label: const Text('Desfazer'),
                  ),
              ],
            ),
          );
        }
        return SheetFrame(
          title: 'Pilha',
          subtitle: plural(list.length, 'peça', 'peças'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegTabs<String>(
                options: const [('uma', 'Uma a uma'), ('todas', 'Todas')],
                value: _mode,
                onChanged: (v) => setState(() => _mode = v),
              ),
              const SizedBox(height: 16),
              if (_mode == 'todas') ..._all(list) else ..._single(list),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => store.autoDecide(),
                    icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                    label: Text(_mode == 'todas' ? 'Automático em todas' : 'Automático'),
                  ),
                  if (store.undo != null)
                    TextButton.icon(
                      onPressed: store.doUndo,
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: const Text('Desfazer'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  /// Todas as peças da pilha de uma vez, cada uma com Guardar e Cesto.
  List<Widget> _all(List<Piece> list) => [
        for (final p in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(width: 56, height: 56, child: PieceArt(p, radius: 12, padding: 6)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      Text('${relDay(p.lastUse)} · ${plural(p.since, 'uso', 'usos')}',
                          style: const TextStyle(fontSize: 12, color: C.text2)),
                    ],
                  ),
                ),
                IconButton.outlined(
                  tooltip: 'Guardar ${p.name}',
                  onPressed: () => store.sendPilha(p.id, 'guardado'),
                  icon: const Icon(Icons.checkroom_outlined, color: C.success),
                ),
                const SizedBox(width: 4),
                IconButton.outlined(
                  tooltip: '${p.name} para o cesto',
                  onPressed: () => store.sendPilha(p.id, 'cesto'),
                  icon: const Icon(Icons.shopping_basket_outlined, color: C.warnText),
                ),
              ],
            ),
          ),
      ];

  /// Uma peça por vez: → cesto, ← guardar, ↓ pular.
  List<Widget> _single(List<Piece> list) {
    final top = list.first;
    final rule = store.ruleOf(top);
    return [
      const Text('→ cesto · ← guardar · ↓ pular',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: C.text2)),
      const SizedBox(height: 8),
      SizedBox(
        height: 340,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            for (var i = 2; i >= 1; i--)
              if (list.length > i)
                Positioned(
                  top: i * 12.0,
                  child: Transform.scale(
                    scale: 1 - i * 0.05,
                    child: Container(
                      width: 260,
                      height: 310,
                      decoration: BoxDecoration(
                        color: C.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: C.line),
                      ),
                    ),
                  ),
                ),
            // Arrasto vertical aqui dentro ganha da rolagem da janela.
            GestureDetector(
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 250 && list.length > 1) _skip(top);
              },
              child: Dismissible(
                key: ValueKey('pilha-${top.id}-$_version'),
                direction: DismissDirection.horizontal,
                onDismissed: (d) {
                  _version++;
                  store.sendPilha(top.id, d == DismissDirection.startToEnd ? 'cesto' : 'guardado');
                },
                background: _swipeLabel('Cesto', Icons.shopping_basket_outlined, const Color(0xFF7A4F0E), Alignment.centerLeft),
                secondaryBackground: _swipeLabel('Guardar', Icons.checkroom_outlined, C.success, Alignment.centerRight),
                child: Container(
                  width: 260,
                  height: 310,
                  decoration: BoxDecoration(
                    color: C.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: C.line),
                    boxShadow: const [BoxShadow(color: Color(0x241D2930), blurRadius: 28, offset: Offset(0, 12))],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: PieceArt(top, radius: 0, padding: 32)),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(top.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            Text(
                              '${relDay(top.lastUse)} · ${plural(top.since, 'uso', 'usos')}',
                              style: const TextStyle(fontSize: 12, color: C.text2),
                            ),
                            Text(
                              rule == 'cesto' ? 'Vai para o cesto' : 'Volta a ser guardada',
                              style: const TextStyle(fontSize: 12, color: C.primaryDark, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      Text('1 de ${list.length}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: C.text2)),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => store.sendPilha(top.id, 'guardado'),
              icon: const Icon(Icons.arrow_back_rounded, color: C.success),
              label: const Text('Guardar'),
            ),
          ),
          const SizedBox(width: 8),
          if (list.length > 1) ...[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _skip(top),
                icon: const Icon(Icons.arrow_downward_rounded),
                label: const Text('Pular'),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => store.sendPilha(top.id, 'cesto'),
              icon: const Icon(Icons.arrow_forward_rounded, color: C.warnText),
              label: const Text('Cesto'),
            ),
          ),
        ],
      ),
    ];
  }

  Widget _swipeLabel(String text, IconData icon, Color color, Alignment align) {
    return Align(
      alignment: align,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

// ============================================================== Cesto
Future<void> showCesto(BuildContext context) => showAppSheet(context, (_) => const CestoSheet());

class CestoSheet extends StatefulWidget {
  const CestoSheet({super.key});
  @override
  State<CestoSheet> createState() => _CestoSheetState();
}

class _CestoSheetState extends State<CestoSheet> {
  final Set<String> _off = {};

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.cesto;
        final checked = list.where((p) => !_off.contains(p.id)).map((p) => p.id).toList();
        return SheetFrame(
          title: 'Cesto',
          subtitle: list.isEmpty ? null : plural(list.length, 'peça', 'peças'),
          footer: list.isEmpty
              ? null
              : FilledButton.icon(
                  onPressed: checked.isEmpty
                      ? null
                      : () async {
                          final ok = await confirmDialog(
                            context,
                            title: 'Lavar ${plural(checked.length, 'peça', 'peças')}?',
                            text: 'Elas voltam limpas ao guarda-roupas.',
                            confirmLabel: 'Lavar',
                          );
                          if (ok) {
                            store.wash(checked);
                            _off.clear();
                          }
                        },
                  icon: const Icon(Icons.local_laundry_service_outlined),
                  label: Text('Lavar · ${checked.length}'),
                ),
          child: list.isEmpty
              ? const EmptyState(icon: Icons.shopping_basket_outlined, text: 'Cesto vazio.')
              : Column(
                  children: [
                    for (final p in list)
                      Opacity(
                        opacity: _off.contains(p.id) ? 0.5 : 1,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            children: [
                              Checkbox(
                                value: !_off.contains(p.id),
                                activeColor: C.primary,
                                onChanged: (v) => setState(() {
                                  if (v == true) {
                                    _off.remove(p.id);
                                  } else {
                                    _off.add(p.id);
                                  }
                                }),
                              ),
                              SizedBox(width: 52, height: 52, child: PieceArt(p, radius: 12, padding: 6)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                    Text(plural(p.since, 'uso', 'usos'),
                                        style: const TextStyle(fontSize: 12, color: C.text2)),
                                  ],
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => store.setStatus(p.id, 'emUso'),
                                icon: const Icon(Icons.undo_rounded, size: 18),
                                label: const Text('Voltar à pilha', style: TextStyle(fontSize: 13)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  minimumSize: const Size(0, 40),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }
}

// ============================================================== Confirmar uso
Future<void> showConfirmUse(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  return showAppSheet(context, (_) => ConfirmUseSheet(messenger: messenger));
}

class ConfirmUseSheet extends StatefulWidget {
  final ScaffoldMessengerState messenger;
  const ConfirmUseSheet({super.key, required this.messenger});
  @override
  State<ConfirmUseSheet> createState() => _ConfirmUseSheetState();
}

class _ConfirmUseSheetState extends State<ConfirmUseSheet> {
  int _day = todayDay();

  @override
  Widget build(BuildContext context) {
    final day = _day;
    final pieces = store.sel.ids().map(store.byId).whereType<Piece>().toList();
    final okN = pieces.where((p) => !store.usedOn(p.id, day)).length;
    return SheetFrame(
      title: 'Confirmar uso',
      footer: FilledButton(
        onPressed: okN == 0
            ? null
            : () {
                final r = store.confirmUse(day);
                Navigator.pop(context);
                final text = '${plural(r.$1, 'uso registrado', 'usos registrados')}.';
                widget.messenger.hideCurrentSnackBar();
                widget.messenger.showSnackBar(SnackBar(content: Text(text)));
              },
        child: Text(okN == 0 ? 'Já registrado' : 'Registrar ${plural(okN, 'uso', 'usos')}'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DayField(day: _day, onChanged: (d) => setState(() => _day = d)),
          const SizedBox(height: 16),
          for (final p in pieces)
            Opacity(
              opacity: store.usedOn(p.id, day) ? 0.55 : 1,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(width: 48, height: 48, child: PieceArt(p, radius: 12, padding: 6)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          Text(
                            store.usedOn(p.id, day) ? 'Já registrada' : store.typeOf(p).name,
                            style: TextStyle(
                              fontSize: 12,
                              color: store.usedOn(p.id, day) ? C.warnText : C.text2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================== Criar look
/// Cria um look com as peças selecionadas no Início.
Future<void> showSaveLook(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  return showAppSheet(context, (_) => LookFormSheet(messenger: messenger));
}

/// Edita nome, ocasião, cores e foto de um look salvo.
Future<void> showEditLook(BuildContext context, String id) {
  final messenger = ScaffoldMessenger.of(context);
  return showAppSheet(context, (_) => LookFormSheet(messenger: messenger, editId: id));
}

class LookFormSheet extends StatefulWidget {
  final ScaffoldMessengerState messenger;
  final String? editId;
  const LookFormSheet({super.key, required this.messenger, this.editId});
  @override
  State<LookFormSheet> createState() => _LookFormSheetState();
}

class _LookFormSheetState extends State<LookFormSheet> {
  final _name = TextEditingController();
  final List<String> _occs = [];
  final List<ColorTag> _colors = [];
  String? _photo;
  bool _force = false;
  bool _newOcc = false;
  final _occName = TextEditingController();
  String? _occError;

  bool get _editing => widget.editId != null;

  void _addOccasion() {
    final err = store.addOccasion(_occName.text);
    if (err != null) {
      setState(() => _occError = err);
      return;
    }
    setState(() {
      _occs.add(_occName.text.trim());
      _occName.clear();
      _newOcc = false;
      _occError = null;
    });
  }

  @override
  void initState() {
    super.initState();
    final l = store.lookById(widget.editId);
    if (l != null) {
      _name.text = l.name;
      _occs.addAll(l.occasions);
      _colors.addAll(l.colors);
      _photo = l.photoPath;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _occName.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final path = await pickAppPhoto(context, source);
    if (path != null && mounted) setState(() => _photo = path);
  }

  void _save() {
    final n = _name.text.trim();
    if (n.isEmpty) {
      setState(() => _force = true);
      return;
    }
    if (_editing) {
      store.updateLook(widget.editId!, name: n, occasions: _occs, colors: _colors, photoPath: _photo);
    } else {
      store.saveLook(n, _occs, colors: _colors, photoPath: _photo);
    }
    Navigator.pop(context);
    widget.messenger.showSnackBar(SnackBar(content: Text(_editing ? 'Look atualizado.' : 'Look salvo.')));
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _photo != null && File(_photo!).existsSync();
    final occasions = <String>{...store.occasions, ..._occs}.toList();
    return SheetFrame(
      title: _editing ? 'Editar look' : 'Novo look',
      footer: FilledButton(onPressed: _save, child: const Text('Salvar look')),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---- foto (opcional)
          Container(
            height: 180,
            decoration: BoxDecoration(color: C.tile, borderRadius: BorderRadius.circular(20)),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                if (hasPhoto)
                  Positioned.fill(child: Image.file(File(_photo!), fit: BoxFit.cover))
                else
                  const Center(child: Icon(Icons.add_a_photo_outlined, size: 40, color: C.text2)),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => _pick(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Câmera'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonalIcon(
                        onPressed: () => _pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Galeria'),
                      ),
                      if (hasPhoto) ...[
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: 'Remover foto',
                          onPressed: () => setState(() => _photo = null),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          RequiredField(
            controller: _name,
            label: 'Nome',
            message: 'Dê um nome ao look.',
            hint: 'Ex.: Reunião de sexta',
            forceError: _force,
          ),
          const SizedBox(height: 24),
          const SectionLabel('Ocasiões'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in occasions)
                Pill(
                  label: o,
                  selected: _occs.contains(o),
                  onTap: () => setState(() {
                    if (!_occs.remove(o)) _occs.add(o);
                  }),
                ),
              Pill(
                label: 'Nova',
                selected: false,
                leading: const Icon(Icons.add_rounded),
                onTap: () => setState(() {
                  _newOcc = true;
                  _occError = null;
                }),
              ),
            ],
          ),
          if (_newOcc) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _occName,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addOccasion(),
                    onChanged: (_) {
                      if (_occError != null) setState(() => _occError = null);
                    },
                    decoration: InputDecoration(labelText: 'Nova ocasião', hintText: 'Ex.: Academia', errorText: _occError),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 52,
                  child: OutlinedButton(onPressed: _addOccasion, child: const Text('Criar')),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          const SectionLabel('Cores principais'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in store.allColors)
                ColorSwatchButton(
                  color: c,
                  selected: _colors.any((x) => x.name == c.name && x.hex == c.hex),
                  onTap: () => setState(() {
                    final i = _colors.indexWhere((x) => x.name == c.name && x.hex == c.hex);
                    if (i >= 0) {
                      _colors.removeAt(i);
                    } else {
                      _colors.add(c);
                    }
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================== Ver todas (galeria de uma parte)
Future<void> showPicker(BuildContext context, String key) =>
    showAppSheet(context, (_) => PickerSheet(sectionKey: key));

class PickerSheet extends StatelessWidget {
  final String sectionKey;
  const PickerSheet({super.key, required this.sectionKey});

  @override
  Widget build(BuildContext context) {
    final list = store.sectionItems(sectionKey);
    final layered = sectionKey == 'cima' || sectionKey == 'baixo';
    final slot = store.slotId(sectionKey);
    const titles = {'cima': 'Parte de cima', 'baixo': 'Parte de baixo', 'calcado': 'Calçados', 'acess': 'Acessórios'};
    return SheetFrame(
      title: titles[sectionKey] ?? '',
      subtitle: layered ? 'Camada ${store.sel.layer[sectionKey]! + 1}' : null,
      child: list.isEmpty
          ? const EmptyState(icon: Icons.checkroom_outlined, text: 'Nenhuma peça.')
          : GalleryGrid(
              pieces: list,
              selectedIds: sectionKey == 'acess' ? store.sel.acess : [if (slot != null) slot],
              onTap: (p) {
                store.pick(sectionKey, p.id, toggle: sectionKey == 'acess');
                Navigator.pop(context);
              },
            ),
    );
  }
}

/// Grade de peças em 3 colunas.
class GalleryGrid extends StatelessWidget {
  final List<Piece> pieces;
  final List<String> selectedIds;
  final ValueChanged<Piece> onTap;
  final String Function(Piece)? subtitle;
  const GalleryGrid({super.key, required this.pieces, required this.selectedIds, required this.onTap, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.66,
      children: [
        for (final p in pieces)
          GestureDetector(
            onTap: () => onTap(p),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 0.92,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selectedIds.contains(p.id) ? C.primaryDark : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: PieceArt(p, radius: 13, padding: 10),
                  ),
                ),
                const SizedBox(height: 4),
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                Text(subtitle != null ? subtitle!(p) : plural(p.total, 'uso', 'usos'),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: C.text2)),
              ],
            ),
          ),
      ],
    );
  }
}

// ============================================================== Escolher look (Início)
Future<void> showLookPicker(BuildContext context) => showAppSheet(context, (_) => const LookPickerSheet());

class LookPickerSheet extends StatelessWidget {
  const LookPickerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final looks = List<Look>.of(store.looks)
      ..sort((a, b) => a.fav != b.fav ? (a.fav ? -1 : 1) : a.name.compareTo(b.name));
    return SheetFrame(
      title: 'Looks',
      child: looks.isEmpty
          ? const EmptyState(icon: Icons.style_outlined, text: 'Nenhum look salvo.')
          : GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.78,
              children: [
                for (final l in looks)
                  Semantics(
                    button: true,
                    label: 'Usar ${l.name}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.pop(context);
                        store.useLook(l.id);
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(color: C.tile, borderRadius: BorderRadius.circular(16)),
                              child: LookArt(l, radius: 12),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              if (l.fav) ...[
                                const Icon(Icons.star_rounded, size: 16, color: C.secondary),
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(l.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                          Text(l.occasion.isEmpty ? plural(l.uses, 'uso', 'usos') : l.occasion,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: C.text2)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
