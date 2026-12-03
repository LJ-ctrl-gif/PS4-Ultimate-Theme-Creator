import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(const OrbitApp());
const crimson = Color(0xFFFF2448);
const silver = Color(0xFFC5C7CE);
const panel = Color(0xFF111114);

class OrbitSlotDefinition {
  const OrbitSlotDefinition(this.id, this.title, this.group, this.kind);
  final String id, title, group, kind;
}

const orbitSlots = <OrbitSlotDefinition>[
  OrbitSlotDefinition('background_home', 'Home background', 'Backgrounds', 'image'),
  OrbitSlotDefinition('background_function', 'Function screen background', 'Backgrounds', 'image'),
  OrbitSlotDefinition('background_thumbnail', 'Theme list thumbnail', 'Backgrounds', 'image'),
  OrbitSlotDefinition('background_icon', 'Theme icon artwork', 'Backgrounds', 'image'),
  OrbitSlotDefinition('function_community', 'Community', 'Function icons', 'image'),
  OrbitSlotDefinition('function_event', 'Event', 'Function icons', 'image'),
  OrbitSlotDefinition('function_friend', 'Friend', 'Function icons', 'image'),
  OrbitSlotDefinition('function_message', 'Message', 'Function icons', 'image'),
  OrbitSlotDefinition('function_notification', 'Notification', 'Function icons', 'image'),
  OrbitSlotDefinition('function_party', 'Party', 'Function icons', 'image'),
  OrbitSlotDefinition('function_power', 'Power', 'Function icons', 'image'),
  OrbitSlotDefinition('function_setting', 'Settings', 'Function icons', 'image'),
  OrbitSlotDefinition('function_trophy', 'Trophy', 'Function icons', 'image'),
  OrbitSlotDefinition('content_01', 'Content icon 01', 'Content icons', 'image'),
  OrbitSlotDefinition('content_02', 'Content icon 02', 'Content icons', 'image'),
  OrbitSlotDefinition('content_03', 'Content icon 03', 'Content icons', 'image'),
  OrbitSlotDefinition('content_04', 'Content icon 04', 'Content icons', 'image'),
  OrbitSlotDefinition('content_05', 'Content icon 05', 'Content icons', 'image'),
  OrbitSlotDefinition('content_06', 'Content icon 06', 'Content icons', 'image'),
  OrbitSlotDefinition('content_07', 'Content icon 07', 'Content icons', 'image'),
  OrbitSlotDefinition('content_08', 'Content icon 08', 'Content icons', 'image'),
  OrbitSlotDefinition('content_09', 'Content icon 09', 'Content icons', 'image'),
  OrbitSlotDefinition('content_10', 'Content icon 10', 'Content icons', 'image'),
  OrbitSlotDefinition('audio_bgm_home', 'Home background music', 'Audio', 'audio'),
  OrbitSlotDefinition('audio_se_decide', 'Confirm sound', 'Audio', 'audio'),
  OrbitSlotDefinition('audio_se_cursor', 'Navigation sound', 'Audio', 'audio'),
  OrbitSlotDefinition('audio_se_cancel', 'Cancel sound', 'Audio', 'audio'),
];

class OrbitApp extends StatelessWidget {
  const OrbitApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ORBIT THEME STUDIO', debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark(primary: crimson, surface: panel, secondary: silver), useMaterial3: true,
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: panel,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF34343A))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF34343A))))),
    home: const OrbitHome());
}

class OrbitProject {
  OrbitProject({required this.id, required this.name, required this.createdAt, this.assets = const [], this.slots = const {}});
  final String id;
  String name;
  final String createdAt;
  List<Map<String, String>> assets;
  Map<String, String> slots;

  Map<String, dynamic> toJson() => {
    'schema': 2,
    'id': id,
    'name': name,
    'createdAt': createdAt,
    'assets': assets,
    'slots': slots,
  };

  factory OrbitProject.fromJson(Map<String, dynamic> j) => OrbitProject(
    id: j['id'] as String,
    name: j['name'] as String,
    createdAt: j['createdAt'] as String,
    assets: (j['assets'] as List? ?? []).map((e) => Map<String, String>.from(e as Map)).toList(),
    slots: Map<String, String>.from(j['slots'] as Map? ?? {}),
  );
}

class OrbitHome extends StatefulWidget {
  const OrbitHome({super.key});
  @override
  State<OrbitHome> createState() => _OrbitHomeState();
}
class _OrbitHomeState extends State<OrbitHome> {
  int tab = 0;
  Directory? root;
  List<OrbitProject> projects = [];
  OrbitProject? active;
  bool busy = false;
  String? error;
  final nameController = TextEditingController();
  final address = TextEditingController(text: 'http://127.0.0.1:8000');
  final player = AudioPlayer();
  WebViewController? browser;
  String? playing;

  @override
  void initState() { super.initState(); _loadWorkspace(); }
  Future<void> _loadWorkspace() async {
    final docs = await getApplicationDocumentsDirectory();
    root = Directory('${docs.path}/ORBIT/projects');
    await root!.create(recursive: true);
    final found = <OrbitProject>[];
    await for (final entity in root!.list()) {
      if (entity is! Directory) continue;
      final file = File('${entity.path}/project.json');
      if (!await file.exists()) continue;
      try { found.add(OrbitProject.fromJson(jsonDecode(await file.readAsString()))); } catch (_) {}
    }
    found.sort((a,b) => b.createdAt.compareTo(a.createdAt));
    if (mounted) setState(() => projects = found);
  }
  Future<void> _save(OrbitProject p) async {
    final dir = Directory('${root!.path}/${p.id}');
    await dir.create(recursive: true);
    await File('${dir.path}/project.json').writeAsString(const JsonEncoder.withIndent('  ').convert(p.toJson()));
    if (mounted) setState(() {});
  }
  Future<void> _createProject() async {
    nameController.clear();
    final name = await showDialog<String>(context: context, builder: (c) => AlertDialog(
      backgroundColor: panel, title: const Text('NEW PROJECT'),
      content: TextField(controller: nameController, autofocus: true, decoration: const InputDecoration(labelText: 'Theme name')),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('CANCEL')),
        FilledButton(onPressed: () => Navigator.pop(c, nameController.text.trim()), child: const Text('CREATE'))]));
    if (name == null || name.isEmpty) return;
    final p = OrbitProject(id: DateTime.now().microsecondsSinceEpoch.toString(), name: name, createdAt: DateTime.now().toIso8601String());
    await _save(p); await _loadWorkspace();
    if (mounted) setState(() { active = p; tab = 1; });
  }
  Future<void> _importAssets() async {
    if (active == null || busy) return;
    final picked = await FilePicker.platform.pickFiles(allowMultiple: true, withData: true);
    if (picked == null) return;
    setState(() { busy = true; error = null; });
    try {
      final dir = Directory('${root!.path}/${active!.id}/assets'); await dir.create(recursive: true);
      for (final f in picked.files) {
        final bytes = f.bytes; if (bytes == null) continue;
        final safe = f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
        final unique = '${DateTime.now().microsecondsSinceEpoch}_$safe';
        await File('${dir.path}/$unique').writeAsBytes(bytes, flush: true);
        final ext = safe.contains('.') ? safe.split('.').last.toLowerCase() : '';
        final kind = ['png','jpg','jpeg','webp'].contains(ext) ? 'image' :
          (['mp3','wav','ogg','m4a','aac','flac'].contains(ext) ? 'audio' : 'file');
        active!.assets.add({'name': f.name, 'file': unique, 'kind': kind, 'bytes': bytes.length.toString()});
      }
      await _save(active!);
    } catch (e) { error = 'Import failed: $e'; }
    if (mounted) setState(() => busy = false);
  }
  Future<void> _play(Map<String,String> a) async {
    try {
      if (playing == a['file']) { await player.stop(); setState(() => playing = null); return; }
      await player.stop();
      await player.play(DeviceFileSource('${root!.path}/${active!.id}/assets/${a['file']}'));
      setState(() => playing = a['file']);
    } catch (e) { setState(() => error = 'Audio preview failed: $e'); }
  }
  Future<void> _assignSlot(OrbitSlotDefinition slot) async {
    if (active == null) return;
    final eligible = active!.assets.where((a) => a['kind'] == slot.kind).toList();
    final selected = await showModalBottomSheet<String>(
      context: context, backgroundColor: panel, isScrollControlled: true,
      builder: (context) => SafeArea(child: SizedBox(height: MediaQuery.of(context).size.height * .65,
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(16), child: Text('ASSIGN ${slot.title.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1))),
          Expanded(child: eligible.isEmpty
            ? Center(child: Text('No ${slot.kind} assets imported yet.'))
            : ListView(children: [
                ListTile(leading: const Icon(Icons.block, color: Colors.white54), title: const Text('Clear slot'),
                  onTap: () => Navigator.pop(context, '__clear__')),
                ...eligible.map((a) => ListTile(
                  leading: slot.kind == 'image'
                    ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(
                        File('${root!.path}/${active!.id}/assets/${a['file']}'),
                        width: 44, height: 44, fit: BoxFit.cover,
                        errorBuilder: (_,__,___) => const Icon(Icons.image)))
                    : const Icon(Icons.graphic_eq, color: crimson),
                  title: Text(a['name'] ?? 'Asset', maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${a['bytes']} bytes'),
                  onTap: () => Navigator.pop(context, a['file']),
                )),
              ])),
        ]))),
    );
    if (selected == null) return;
    if (selected == '__clear__') { active!.slots.remove(slot.id); }
    else { active!.slots[slot.id] = selected; }
    await _save(active!);
  }

  Map<String, String>? _assetForSlot(String slotId) {
    final file = active?.slots[slotId];
    if (file == null || active == null) return null;
    for (final asset in active!.assets) {
      if (asset['file'] == file) return asset;
    }
    return null;
  }

  Widget _slotEditor() {
    if (active == null) return const Center(child: Text('Open a project first.'));
    final groups = <String, List<OrbitSlotDefinition>>{};
    for (final slot in orbitSlots) {
      groups.putIfAbsent(slot.group, () => []).add(slot);
    }
    return ListView(padding: const EdgeInsets.all(12), children: [
      Padding(padding: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('THEME SLOT EDITOR', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('${active!.slots.length} of ${orbitSlots.length} slots assigned • saved in this project', style: const TextStyle(color: silver)),
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.info_outline, color: silver, size: 17), const SizedBox(width: 6),
          const Expanded(child: Text('These are project asset assignments. The full theme engine still performs PS4 format conversion and compatibility validation.', style: TextStyle(color: Colors.white54, fontSize: 12))),
        ]),
      ])),
      ...groups.entries.map((group) => Card(color: panel, margin: const EdgeInsets.symmetric(vertical: 6),
        child: Padding(padding: const EdgeInsets.all(10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.all(6), child: Text(group.key.toUpperCase(), style: const TextStyle(color: crimson, fontWeight: FontWeight.bold, letterSpacing: 1))),
          ...group.value.map((slot) {
            final assigned = _assetForSlot(slot.id);
            final path = assigned == null ? null : '${root!.path}/${active!.id}/assets/${assigned['file']}';
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 6),
              leading: slot.kind == 'image' && path != null
                ? ClipRRect(borderRadius: BorderRadius.circular(7), child: Image.file(File(path), width: 42, height: 42, fit: BoxFit.cover,
                    errorBuilder: (_,__,___) => const Icon(Icons.broken_image, color: crimson)))
                : Icon(slot.kind == 'audio' ? Icons.graphic_eq : Icons.image_outlined, color: assigned == null ? Colors.white38 : crimson),
              title: Text(slot.title),
              subtitle: Text(assigned?['name'] ?? 'Not assigned', maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: assigned == null ? Colors.white54 : silver)),
              trailing: const Icon(Icons.chevron_right, color: silver),
              onTap: () => _assignSlot(slot),
            );
          }),
        ]))),
      ),
      const Padding(padding: EdgeInsets.all(8), child: Text('Tip: import your media in the Editor tab first, then tap a slot to assign it.', style: TextStyle(color: Colors.white54))),
    ]);
  }

  Widget _homeMockup() {
    final background = _assetForSlot('background_home');
    final path = background == null ? null : '${root!.path}/${active!.id}/assets/${background['file']}';
    final functionSlots = orbitSlots.where((s) => s.id.startsWith('function_')).toList();
    return Container(
      height: 300, decoration: BoxDecoration(
        color: const Color(0xFF202027), borderRadius: BorderRadius.circular(18),
        image: path == null ? null : DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover,
          onError: (_,__) {}),
      ),
      child: Stack(children: [
        Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Colors.black.withValues(alpha: .20), Colors.black.withValues(alpha: .88)])))),
        Positioned(left: 18, top: 16, child: Text('ORBIT  /  PS4 HOME CONCEPT',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 1))),
        Positioned(left: 18, right: 18, bottom: 24, child: Wrap(spacing: 9, runSpacing: 9,
          children: functionSlots.map((slot) {
            final a = _assetForSlot(slot.id);
            final imagePath = a == null ? null : '${root!.path}/${active!.id}/assets/${a['file']}';
            return Container(width: 48, height: 48, decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .65), border: Border.all(color: silver.withValues(alpha: .55)),
              borderRadius: BorderRadius.circular(9)),
              child: imagePath == null
                ? const Icon(Icons.apps, color: silver, size: 23)
                : ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(imagePath), fit: BoxFit.cover,
                    errorBuilder: (_,__,___) => const Icon(Icons.apps, color: silver))),
            );
          }).toList())),
      ]),
    );
  }

  Widget _validateSlots() {
    final home = _assetForSlot('background_home');
    final missing = orbitSlots.where((s) => active!.slots.containsKey(s.id) && _assetForSlot(s.id) == null).toList();
    return Card(color: panel, child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('PROJECT CHECK', style: TextStyle(color: silver, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Row(children: [
        Icon(home == null ? Icons.warning_amber : Icons.check_circle, color: home == null ? Colors.orangeAccent : Colors.greenAccent),
        const SizedBox(width: 8), Expanded(child: Text(home == null ? 'Home background not assigned yet.' : 'Home background is assigned.')),
      ]),
      if (missing.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${missing.length} slot assignment(s) point to missing assets.', style: const TextStyle(color: Colors.orangeAccent))),
      const SizedBox(height: 6),
      const Text('This checks local assignments only; image dimensions, PS4 conversion and package requirements must be checked by the theme engine.', style: TextStyle(color: Colors.white54, fontSize: 12)),
    ])));
  }

  Future<void> _backup() async {
    if (active == null) return;
    setState(() { busy = true; error = null; });
    try {
      final dir = Directory('${root!.path}/${active!.id}'); final archive = Archive();
      await for (final entity in dir.list(recursive: true)) {
        if (entity is File) {
          final rel = entity.path.substring(dir.path.length + 1).replaceAll('\\', '/');
          archive.addFile(ArchiveFile(rel, await entity.length(), await entity.readAsBytes()));
        }
      }
      final bytes = Uint8List.fromList(ZipEncoder().encode(archive));
      await FilePicker.platform.saveFile(dialogTitle: 'Save ORBIT project backup',
        fileName: '${active!.name.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}.orbit.zip', bytes: bytes);
    } catch (e) { error = 'Backup failed: $e'; }
    if (mounted) setState(() => busy = false);
  }
  Future<void> _restore() async {
    if (busy) return;
    final pick = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['zip'], withData: true);
    if (pick == null || pick.files.single.bytes == null) return;
    setState(() { busy = true; error = null; });
    try {
      final decoded = ZipDecoder().decodeBytes(pick.files.single.bytes!);
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      final target = Directory('${root!.path}/$id'); await target.create(recursive: true);
      for (final item in decoded.files) {
        if (!item.isFile) continue;
        final name = item.name.replaceAll('\\', '/');
        if (name.startsWith('/') || name.split('/').any((p) => p == '..')) continue;
        final out = File('${target.path}/$name'); await out.parent.create(recursive: true);
        await out.writeAsBytes(item.content as List<int>, flush: true);
      }
      final meta = File('${target.path}/project.json');
      if (!await meta.exists()) throw Exception('This ZIP is not an ORBIT project backup.');
      final json = jsonDecode(await meta.readAsString()) as Map<String,dynamic>;
      json['id'] = id; json['name'] = '${json['name']} (Restored)';
      final restored = OrbitProject.fromJson(json);
      await meta.writeAsString(const JsonEncoder.withIndent('  ').convert(restored.toJson()));
      await _loadWorkspace();
      if (mounted) setState(() { active = restored; tab = 1; });
    } catch (e) { error = 'Restore failed: $e'; }
    if (mounted) setState(() => busy = false);
  }
  void _connect() {
    final uri = Uri.tryParse(address.text.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty || !{'http','https'}.contains(uri.scheme)) {
      setState(() => error = 'Enter a valid local studio URL.'); return;
    }
    setState(() {
      error = null;
      browser = WebViewController()..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(onWebResourceError: (e) {
          if (e.isForMainFrame ?? false) setState(() => error = 'Cannot reach the theme server. Check that it is running.');
        }))..loadRequest(uri);
    });
  }
  @override
  void dispose() { nameController.dispose(); address.dispose(); player.dispose(); super.dispose(); }

  Widget _assetList() {
    if (active!.assets.isEmpty) return const Center(child: Text('No assets yet. Import images or audio to begin.', style: TextStyle(color: Colors.white54)));
    return ListView.builder(itemCount: active!.assets.length, itemBuilder: (c,i) {
      final a = active!.assets[i]; final path = '${root!.path}/${active!.id}/assets/${a['file']}';
      return Card(color: panel, child: ListTile(
        leading: a['kind'] == 'image' ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(path), width: 48, height: 48, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.image))) :
          Icon(a['kind'] == 'audio' ? Icons.graphic_eq : Icons.insert_drive_file, color: crimson),
        title: Text(a['name'] ?? 'Asset', maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${a['kind']} • ${a['bytes']} bytes', style: const TextStyle(color: Colors.white54)),
        trailing: a['kind'] == 'audio' ? IconButton(icon: Icon(playing == a['file'] ? Icons.stop : Icons.play_arrow, color: crimson), onPressed: () => _play(a)) : null));
    });
  }
  Widget _editor() {
    final images = active!.assets.where((a) => a['kind'] == 'image').toList();
    final imageCards = images.map<Widget>((a) {
      final file = File('${root!.path}/${active!.id}/assets/${a['file']}');
      return Padding(
        padding: const EdgeInsets.only(right: 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(file, width: 220, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox(width: 220, child: Icon(Icons.broken_image))),
        ),
      );
    }).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(active!.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text('${active!.assets.length} local assets • saved on this device', style: const TextStyle(color: silver)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: busy ? null : _importAssets, icon: const Icon(Icons.add_photo_alternate), label: const Text('IMPORT')),
          OutlinedButton.icon(onPressed: busy ? null : _backup, icon: const Icon(Icons.archive), label: const Text('BACKUP')),
          OutlinedButton.icon(onPressed: () => setState(() => tab = 3), icon: const Icon(Icons.preview), label: const Text('PREVIEW')),
        ]),
      ])),
      if (imageCards.isNotEmpty)
        SizedBox(height: 145, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: imageCards)),
      const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 4), child: Text('PROJECT ASSETS', style: TextStyle(color: silver, letterSpacing: 1, fontWeight: FontWeight.bold))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: _validateSlots()),
      Expanded(child: _assetList()),
    ]);
  }
  Widget _preview() {
    if (active == null) return const Center(child: Text('Open a project to preview its assets.'));
    final images = active!.assets.where((a) => a['kind'] == 'image').toList();
    if (images.isEmpty) return const Center(child: Text('Import an image to see the local preview.'));
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('LOCAL ASSET PREVIEW', style: TextStyle(color: silver, letterSpacing: 1)), const SizedBox(height: 12),
      ...images.map((a) => Padding(padding: const EdgeInsets.only(bottom: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(File('${root!.path}/${active!.id}/assets/${a['file']}'), width: double.infinity, fit: BoxFit.contain)),
        const SizedBox(height: 6), Text(a['name'] ?? '')]))),
      if (active!.slots.isNotEmpty) ...[
        const SizedBox(height: 18),
        const Text('PS4 HOME SCREEN CONCEPT', style: TextStyle(color: silver, letterSpacing: 1, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        _homeMockup(),
      ],
      const SizedBox(height: 12),
      const Text('Concept preview only — it does not reproduce the PS4 interface pixel-for-pixel or verify package compatibility.', style: TextStyle(color: Colors.white54))]);
  }
  Widget _projects() => projects.isEmpty ? const Center(child: Text('No projects yet. Create your first theme workspace.')) :
    ListView(children: projects.map((p) => Card(color: panel, child: ListTile(
      leading: const Icon(Icons.folder_special, color: crimson), title: Text(p.name), subtitle: Text('${p.assets.length} assets'),
      onTap: () => setState(() { active = p; tab = 1; }))).toList());
  Widget _engine() => browser == null ? ListView(padding: const EdgeInsets.all(18), children: [
    const Icon(Icons.devices, color: crimson, size: 54),
    const Text('CONNECT TO THE EXISTING THEME ENGINE', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
    const SizedBox(height: 14),
    const Text('Use the existing full PS4 editor and its conversion and validation workflow. The native workspace works offline.', textAlign: TextAlign.center, style: TextStyle(color: silver)),
    const SizedBox(height: 18), TextField(controller: address, decoration: const InputDecoration(labelText: 'Local server URL')),
    const SizedBox(height: 12), FilledButton.icon(onPressed: _connect, icon: const Icon(Icons.rocket_launch), label: const Text('CONNECT'))]) :
    Column(children: [Expanded(child: WebViewWidget(controller: browser!)), Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      IconButton(onPressed: () => browser?.goBack(), icon: const Icon(Icons.arrow_back)),
      IconButton(onPressed: () => browser?.reload(), icon: const Icon(Icons.refresh, color: crimson)),
      IconButton(onPressed: () => setState(() => browser = null), icon: const Icon(Icons.home_outlined))])]);

  @override
  Widget build(BuildContext context) {
    final pages = [_projects(), active == null ? const Center(child: Text('Select or create a project first.')) : _editor(), _slotEditor(), _preview(), _engine()];
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.black, title: const Row(children: [
        Icon(Icons.blur_on, color: crimson), SizedBox(width: 9),
        Text('ORBIT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)), SizedBox(width: 7),
        Text('THEME STUDIO', style: TextStyle(color: silver, fontSize: 12, letterSpacing: 1))]),
        actions: [if (tab == 0) IconButton(onPressed: _restore, tooltip: 'Restore backup', icon: const Icon(Icons.restore, color: crimson)), if (tab == 1 && active != null) IconButton(onPressed: busy ? null : _backup, tooltip: 'Backup project', icon: const Icon(Icons.archive, color: crimson))]),
      body: Column(children: [
        if (error != null) Material(color: const Color(0xFF351019), child: ListTile(leading: const Icon(Icons.warning_amber, color: crimson),
          title: Text(error!), trailing: IconButton(onPressed: () => setState(() => error = null), icon: const Icon(Icons.close)))),
        if (busy) const LinearProgressIndicator(color: crimson, backgroundColor: panel),
        Expanded(child: IndexedStack(index: tab, children: pages))]),
      floatingActionButton: tab == 0 ? FloatingActionButton.extended(onPressed: _createProject, backgroundColor: crimson, foregroundColor: Colors.white, icon: const Icon(Icons.add), label: const Text('NEW PROJECT')) : null,
      bottomNavigationBar: NavigationBar(backgroundColor: Colors.black, indicatorColor: const Color(0xFF351019), selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
          NavigationDestination(icon: Icon(Icons.folder_open), label: 'Projects'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Editor'),
          NavigationDestination(icon: Icon(Icons.extension), label: 'Slots'),
          NavigationDestination(icon: Icon(Icons.preview), label: 'Preview'),
          NavigationDestination(icon: Icon(Icons.devices), label: 'PS4 Engine')]));
  }
}
