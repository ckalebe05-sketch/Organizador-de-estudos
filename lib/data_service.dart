import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Os 4 blocos do ENEM, cada um com suas matérias oficiais já prontas.
const blocks = [
  ['lin', 'Linguagens', '💬'],
  ['hum', 'Ciências Humanas', '🌍'],
  ['nat', 'Ciências da Natureza', '🧪'],
  ['mat', 'Matemática', '📐'],
];

const defaultSubjects = {
  'lin': [
    'Português',
    'Literatura',
    'Língua Estrangeira (Inglês/Espanhol)',
    'Artes',
    'Educação Física',
    'Tecnologias da Informação e Comunicação',
  ],
  'hum': ['História', 'Geografia', 'Filosofia', 'Sociologia'],
  'nat': ['Biologia', 'Física', 'Química'],
  'mat': ['Matemática'],
};

class Topic {
  String id, block, name, notes;
  List<String> images; // caminhos de arquivo dentro da pasta do app
  Topic({required this.id, required this.block, required this.name, this.notes = '', List<String>? images})
      : images = images ?? [];

  Map<String, dynamic> toJson() => {'id': id, 'block': block, 'name': name, 'notes': notes, 'images': images};
  factory Topic.fromJson(Map<String, dynamic> j) => Topic(
        id: j['id'],
        block: j['block'],
        name: j['name'],
        notes: j['notes'] ?? '',
        images: List<String>.from(j['images'] ?? []),
      );
}

class DataService {
  List<Topic> topics = [];
  late Directory _dir;

  Future<void> init() async {
    final base = await getApplicationSupportDirectory();
    _dir = Directory('${base.path}/estudos');
    if (!await _dir.exists()) await _dir.create(recursive: true);
    await _load();
    await _ensureDefaults();
  }

  File get _indexFile => File('${_dir.path}/index.json');

  Future<void> _load() async {
    if (!await _indexFile.exists()) {
      topics = [];
      return;
    }
    final list = jsonDecode(await _indexFile.readAsString()) as List;
    topics = list.map((e) => Topic.fromJson(e)).toList();
  }

  Future<void> _save() async {
    await _indexFile.writeAsString(jsonEncode(topics.map((t) => t.toJson()).toList()));
  }

  Future<void> _ensureDefaults() async {
    var changed = false;
    for (final b in blocks) {
      final id = b[0];
      final have = topicsOf(id).map((t) => t.name).toSet();
      for (final name in defaultSubjects[id]!) {
        if (!have.contains(name)) {
          topics.add(Topic(id: '${id}_${name.hashCode}', block: id, name: name));
          changed = true;
        }
      }
    }
    if (changed) await _save();
  }

  List<Topic> topicsOf(String block) {
    final l = topics.where((t) => t.block == block).toList();
    l.sort((a, b) => a.name.compareTo(b.name));
    return l;
  }

  Future<void> addTopic(String block, String name) async {
    topics.add(Topic(id: DateTime.now().microsecondsSinceEpoch.toString(), block: block, name: name));
    await _save();
  }

  Future<void> renameTopic(Topic t, String name) async {
    t.name = name;
    await _save();
  }

  Future<void> deleteTopic(Topic t) async {
    for (final p in t.images) {
      final f = File(p);
      if (await f.exists()) await f.delete();
    }
    topics.removeWhere((x) => x.id == t.id);
    await _save();
  }

  Future<void> saveNotes(Topic t, String notes) async {
    t.notes = notes;
    await _save();
  }

  Future<void> addImageBytes(Topic t, String name, List<int> bytes) async {
    final id = DateTime.now().microsecondsSinceEpoch;
    final ext = name.contains('.') ? name.split('.').last : 'jpg';
    final path = '${_dir.path}/img_$id.$ext';
    await File(path).writeAsBytes(bytes);
    t.images.add(path);
    await _save();
  }

  Future<void> removeImage(Topic t, String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
    t.images.remove(path);
    await _save();
  }
}
