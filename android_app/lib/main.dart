import 'dart:convert';
import 'dart:io';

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
  OrbitProject({required this.id, required this.name, required this.createdAt, this.assets = const []});
  final String id;
  String name;
  final String createdAt;
  List<Map<String, String>> assets;
  Map<String, dynamic> toJson() => {'schema': 1, 'id': id, 'name': name, 'createdAt': createdAt, 'assets': assets};
  factory OrbitProject.fromJson(Map<String, dynamic> j) => OrbitProject(
    id: j['id'] as String, name: j['name'] as String, createdAt: j['createdAt'] as String,
    assets: (j['assets'] as List? ?? []).map((e) => Map<String, String>.from(e as Map)).toList());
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
      final bytes = ZipEncoder().encode(archive);
      if (bytes == null) throw Exception('Could not encode backup archive.');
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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(active!.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5), Text('${active!.assets.length} local assets • saved on this device', style: const TextStyle(color: silver)),
        const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: busy ? null : _importAssets, icon: const Icon(Icons.add_photo_alternate), label: const Text('IMPORT')),
          OutlinedButton.icon(onPressed: busy ? null : _backup, icon: const Icon(Icons.archive), label: const Text('BACKUP')),
          OutlinedButton.icon(onPressed: () => setState(() => tab = 2), icon: const Icon(Icons.preview), label: const Text('PREVIEW'))]) ])),
      if (images.isNotEmpty) SizedBox(height: 145, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
        children: images.map((a) => Padding(padding: const EdgeInsets.only(right: 10),
          child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File('${root!.path}/${active!.id}/assets/${a['file']}'), width: 220, fit: BoxFit.cover)))).toList())),
      const Padding(padding: EdgeInsets.fromLTRB(16,12,16,4), child: Text('PROJECT ASSETS', style: TextStyle(color: silver, letterSpacing: 1, fontWeight: FontWeight.bold))),
      Expanded(child: _assetList())]);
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
      const Text('Asset preview only — not an exact PS4 system simulator.', style: TextStyle(color: Colors.white54))]);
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
    final pages = [_projects(), active == null ? const Center(child: Text('Select or create a project first.')) : _editor(), _preview(), _engine()];
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.black, title: const Row(children: [
        Icon(Icons.blur_on, color: crimson), SizedBox(width: 9),
        Text('ORBIT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)), SizedBox(width: 7),
        Text('THEME STUDIO', style: TextStyle(color: silver, fontSize: 12, letterSpacing: 1))]),
        actions: [if (tab == 0) IconButton(onPressed: _restore, tooltip: 'Restore backup', icon: const Icon(Icons.restore, color: crimson))]),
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
          NavigationDestination(icon: Icon(Icons.preview), label: 'Preview'),
          NavigationDestination(icon: Icon(Icons.extension), label: 'PS4 Engine')]));
  }
}
