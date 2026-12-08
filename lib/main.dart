import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data_service.dart';

const bg = Color(0xFF07080A), card = Color(0xFF0E1013), card2 = Color(0xFF15181C);
const line = Color(0xFF23272C), mute = Color(0xFF8A929A), ink = Color(0xFFF1F3F5);

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Organizador de Estudos',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
          colorScheme: const ColorScheme.dark(primary: Colors.white, surface: card),
          fontFamily: 'Roboto',
          cardColor: card,
          dividerColor: line,
          useMaterial3: true,
        ),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final data = DataService();
  bool ready = false;
  String? block;
  Topic? topic;
  int tab = 0; // 0 notas, 1 imagens
  final notesCtrl = TextEditingController();
  Timer? saveTimer;
  String fontChoice = 'Padrão';

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await data.init();
    final sp = await SharedPreferences.getInstance();
    fontChoice = sp.getString('font') ?? 'Padrão';
    setState(() => ready = true);
  }

  Future<void> _setFont(String f) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('font', f);
    setState(() => fontChoice = f);
  }

  void openTopic(Topic t) {
    topic = t;
    tab = 0;
    notesCtrl.text = t.notes;
    setState(() {});
  }

  void scheduleSave() {
    saveTimer?.cancel();
    saveTimer = Timer(const Duration(milliseconds: 500), () async {
      if (topic != null) await data.saveNotes(topic!, notesCtrl.text);
      if (mounted) setState(() {});
    });
  }

  Future<void> addFolder() async {
    final n = await _ask('Nova pasta', ok: 'Criar');
    if (n == null || n.trim().isEmpty) return;
    await data.addTopic(block!, n.trim());
    setState(() {});
  }

  Future<void> renameFolder(Topic t) async {
    final n = await _ask('Renomear pasta', initial: t.name, ok: 'Salvar');
    if (n == null || n.trim().isEmpty) return;
    await data.renameTopic(t, n.trim());
    setState(() {});
  }

  Future<void> deleteFolder(Topic t) async {
    final ok = await _confirm('Excluir a pasta "${t.name}"?', 'Isso apaga as notas e imagens dela.');
    if (ok != true) return;
    await data.deleteTopic(t);
    topic = null;
    setState(() {});
  }

  Future<void> addImages() async {
    final res = await FilePicker.platform.pickFiles(allowMultiple: true, withData: true, type: FileType.image);
    if (res == null) return;
    for (final f in res.files) {
      if (f.bytes != null) await data.addImageBytes(topic!, f.name, f.bytes!);
    }
    setState(() {});
  }

  Future<String?> _ask(String title, {String initial = '', String ok = 'Salvar'}) {
    final c = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: card2,
        title: Text(title),
        content: TextField(controller: c, autofocus: true, maxLength: 60),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(ok)),
        ],
      ),
    );
  }

  Future<bool?> _confirm(String title, String note) => showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: card2,
          title: Text(title),
          content: Text(note, style: const TextStyle(color: mute)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
          ],
        ),
      );

  void openSettings() => showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: card2,
          title: const Text('Personalizar'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Align(alignment: Alignment.centerLeft, child: Text('Fonte', style: TextStyle(color: mute))),
            const SizedBox(height: 6),
            Wrap(spacing: 8, children: [
              for (final f in ['Padrão', 'Serifada', 'Monoespaçada'])
                ChoiceChip(
                  label: Text(f),
                  selected: fontChoice == f,
                  onSelected: (_) {
                    _setFont(f);
                    Navigator.pop(ctx);
                  },
                ),
            ]),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))],
        ),
      );

  void openCalc() => showDialog(context: context, builder: (_) => const CalcDialog());

  @override
  Widget build(BuildContext context) {
    if (!ready) return const Scaffold(backgroundColor: bg, body: Center(child: CircularProgressIndicator()));
    final fam = fontChoice == 'Serifada' ? 'serif' : fontChoice == 'Monoespaçada' ? 'monospace' : null;
    return DefaultTextStyle.merge(
      style: TextStyle(fontFamily: fam, color: ink),
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: Column(children: [
            _topbar(),
            Expanded(child: _body()),
          ]),
        ),
      ),
    );
  }

  Widget _topbar() => Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
        child: Row(children: [
          if (block != null)
            TextButton.icon(
              onPressed: () => setState(() {
                if (topic != null) {
                  topic = null;
                } else {
                  block = null;
                }
              }),
              icon: const Icon(Icons.arrow_back, color: ink),
              label: const Text('Voltar'),
            )
          else
            const SizedBox(width: 8),
          Expanded(
            child: Text(
              topic?.name ?? (block == null ? 'Organizador de Estudos' : blocks.firstWhere((b) => b[0] == block)[1]),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(onPressed: openCalc, icon: const Icon(Icons.calculate_outlined, color: ink)),
          IconButton(onPressed: openSettings, icon: const Icon(Icons.settings_outlined, color: ink)),
        ]),
      );

  Widget _body() {
    if (block == null) return _home();
    if (topic == null) return _topicList();
    return _topicDetail();
  }

  Widget _home() => GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 1.15,
        children: [
          for (final b in blocks)
            _BlockCard(
              icon: b[2],
              title: b[1],
              count: data.topicsOf(b[0]).length,
              onTap: () => setState(() => block = b[0]),
            ),
        ],
      );

  Widget _topicList() {
    final ts = data.topicsOf(block!);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
          onPressed: addFolder,
          child: const Padding(padding: EdgeInsets.all(12), child: Text('Nova pasta', style: TextStyle(fontWeight: FontWeight.w700))),
        ),
      ),
      const SizedBox(height: 14),
      if (ts.isEmpty)
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text('Nenhuma pasta ainda.', style: TextStyle(color: mute)),
        ),
      for (final t in ts)
        Container(
          margin: const EdgeInsets.only(bottom: 9),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(11), border: Border.all(color: line)),
          child: ListTile(
            title: Row(children: [
              Flexible(child: Text(t.name, overflow: TextOverflow.ellipsis)),
              if (t.notes.trim().isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                  child: const Text('notas', style: TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
            ]),
            trailing: t.images.isNotEmpty ? Text('${t.images.length} imagens', style: const TextStyle(color: mute)) : null,
            onTap: () => openTopic(t),
          ),
        ),
    ]);
  }

  Widget _topicDetail() {
    final t = topic!;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          TextButton(onPressed: () => renameFolder(t), child: const Text('Renomear')),
          TextButton(onPressed: () => deleteFolder(t), child: const Text('Excluir')),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(
            child: _tabBtn('📝 Bloco de notas', tab == 0, () => setState(() => tab = 0)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _tabBtn('🖼️ Prints (${t.images.length})', tab == 1, () => setState(() => tab = 1)),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      Expanded(
        child: tab == 0
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: card2, borderRadius: BorderRadius.circular(14), border: Border.all(color: line)),
                  child: Column(children: [
                    const Align(alignment: Alignment.centerLeft, child: Text('BLOCO DE NOTAS', style: TextStyle(color: mute, letterSpacing: 1.2, fontSize: 12))),
                    const SizedBox(height: 8),
                    Expanded(
                      child: TextField(
                        controller: notesCtrl,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        style: const TextStyle(fontFamily: 'monospace'),
                        decoration: const InputDecoration(border: InputBorder.none, hintText: 'Escreva suas anotações aqui…', hintStyle: TextStyle(color: mute)),
                        onChanged: (_) => scheduleSave(),
                      ),
                    ),
                  ]),
                ),
              )
            : _imagesGrid(t),
      ),
    ]);
  }

  Widget _tabBtn(String label, bool sel, VoidCallback onTap) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: sel ? Colors.white : card,
          foregroundColor: sel ? Colors.black : ink,
          side: BorderSide(color: sel ? Colors.white : line),
        ),
        child: Text(label, overflow: TextOverflow.ellipsis),
      );

  Widget _imagesGrid(Topic t) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
            onPressed: addImages,
            child: const Padding(padding: EdgeInsets.all(12), child: Text('Adicionar print ou foto', style: TextStyle(fontWeight: FontWeight.w700))),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: t.images.isEmpty
                ? const Center(child: Text('Nenhuma imagem ainda.', style: TextStyle(color: mute)))
                : GridView.count(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    children: [
                      for (final p in t.images)
                        Stack(children: [
                          Positioned.fill(
                            child: GestureDetector(
                              onTap: () => showDialog(
                                context: context,
                                builder: (_) => Dialog(child: Image.file(File(p))),
                              ),
                              child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(p), fit: BoxFit.cover)),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: GestureDetector(
                              onTap: () async {
                                await data.removeImage(t, p);
                                setState(() {});
                              },
                              child: const CircleAvatar(radius: 11, backgroundColor: Colors.black87, child: Icon(Icons.close, size: 14, color: Colors.white)),
                            ),
                          ),
                        ]),
                    ],
                  ),
          ),
        ]),
      );
}

class _BlockCard extends StatefulWidget {
  final String icon, title;
  final int count;
  final VoidCallback onTap;
  const _BlockCard({required this.icon, required this.title, required this.count, required this.onTap});
  @override
  State<_BlockCard> createState() => _BlockCardState();
}

class _BlockCardState extends State<_BlockCard> {
  bool hover = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => hover = true),
        onTapCancel: () => setState(() => hover = false),
        onTapUp: (_) => setState(() => hover = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: hover ? Colors.white : line),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [card2, card]),
            boxShadow: hover ? [const BoxShadow(color: Colors.black54, blurRadius: 24, offset: Offset(0, 12))] : [],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.icon, style: const TextStyle(fontSize: 28)),
            const Spacer(),
            Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${widget.count} ${widget.count == 1 ? "pasta" : "pastas"}', style: const TextStyle(color: mute)),
          ]),
        ),
      );
}

class CalcDialog extends StatefulWidget {
  const CalcDialog({super.key});
  @override
  State<CalcDialog> createState() => _CalcDialogState();
}

class _CalcDialogState extends State<CalcDialog> {
  String expr = '';

  void press(String k) {
    setState(() {
      if (k == 'C') {
        expr = '';
        return;
      }
      if (k == '=') {
        try {
          expr = _eval(expr);
        } catch (_) {
          expr = 'Erro';
        }
        return;
      }
      if (expr == 'Erro') expr = '';
      expr += k;
    });
  }

  String _eval(String s) {
    // avaliador simples de expressões com + - × ÷ e parênteses
    s = s.replaceAll('×', '*').replaceAll('÷', '/');
    final tokens = RegExp(r'(\d+\.?\d*|[+\-*/()])').allMatches(s).map((m) => m.group(0)!).toList();
    var pos = 0;
    double parseExpr() {
      var v = parseTerm();
      while (pos < tokens.length && (tokens[pos] == '+' || tokens[pos] == '-')) {
        final op = tokens[pos++];
        final r = parseTerm();
        v = op == '+' ? v + r : v - r;
      }
      return v;
    }

    double parseTerm() {
      var v = parseFactor();
      while (pos < tokens.length && (tokens[pos] == '*' || tokens[pos] == '/')) {
        final op = tokens[pos++];
        final r = parseFactor();
        v = op == '*' ? v * r : v / r;
      }
      return v;
    }

    double parseFactor() {
      if (tokens[pos] == '(') {
        pos++;
        final v = parseExpr();
        pos++; // )
        return v;
      }
      return double.parse(tokens[pos++]);
    }

    final r = parseExpr();
    return r == r.roundToDouble() ? r.toInt().toString() : r.toString();
  }

  Widget key(String k) => Expanded(
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: k == '=' ? Colors.white : ('÷×-+'.contains(k) ? const Color(0xFF1B1E22) : card),
              foregroundColor: k == '=' ? Colors.black : ink,
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: line),
            ),
            onPressed: () {
              HapticFeedback.selectionClick();
              press(k);
            },
            child: Text(k, style: const TextStyle(fontSize: 17)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: card2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: 280,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(color: const Color(0xFF0A0B0D), borderRadius: BorderRadius.circular(10), border: Border.all(color: line)),
                child: Text(expr.isEmpty ? '0' : expr, textAlign: TextAlign.right, style: const TextStyle(fontFamily: 'monospace', fontSize: 24)),
              ),
              for (final row in [
                ['7', '8', '9', '÷'],
                ['4', '5', '6', '×'],
                ['1', '2', '3', '-'],
                ['C', '0', '.', '+'],
              ])
                Row(children: [for (final k in row) key(k)]),
              Row(children: [key('=')]),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar')),
            ]),
          ),
        ),
      );
}
