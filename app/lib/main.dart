import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import 'data/local_database.dart';
import 'models/diary_entry.dart';
import 'services/security_service.dart';
import 'screens/harper_check_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDatabase.instance.database;
  runApp(const DiaryApp());
}

class DiaryApp extends StatefulWidget {
  const DiaryApp({super.key});

  @override
  State<DiaryApp> createState() => _DiaryAppState();
}

class _DiaryAppState extends State<DiaryApp> {
  bool darkMode = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Daire',
        debugShowCheckedModeBanner: false,
        themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        darkTheme: ThemeData.dark(useMaterial3: true).copyWith(colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo, brightness: Brightness.dark)),
        home: AppLockGate(onThemeChanged: (value) => setState(() => darkMode = value)),
      );
}

class AppLockGate extends StatefulWidget {
  const AppLockGate({required this.onThemeChanged, super.key});
  final ValueChanged<bool> onThemeChanged;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  final security = SecurityService();
  bool locked = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _checkLock();
  }

  Future<void> _checkLock() async {
    final hasPin = await security.hasPin();
    if (mounted) setState(() { locked = hasPin; loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (locked) return LockScreen(security: security, onUnlocked: () => setState(() => locked = false));
    return HomeScreen(onThemeChanged: widget.onThemeChanged);
  }
}

class LockScreen extends StatefulWidget {
  const LockScreen({required this.security, required this.onUnlocked, super.key});
  final SecurityService security;
  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final controller = TextEditingController();
  String? error;

  Future<void> unlock() async {
    if (await widget.security.verifyPin(controller.text)) {
      widget.onUnlocked();
    } else if (mounted) {
      setState(() => error = 'Incorrect PIN.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.lock_outline, size: 64),
            const SizedBox(height: 16),
            Text('Your diary is locked', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            TextField(controller: controller, obscureText: true, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'PIN', errorText: error)),
            const SizedBox(height: 12),
            FilledButton(onPressed: unlock, child: const Text('Unlock')),
            FutureBuilder<bool>(future: widget.security.biometricAvailable(), builder: (context, snapshot) => snapshot.data == true ? TextButton.icon(onPressed: () async { if (await widget.security.authenticateBiometric()) widget.onUnlocked(); }, icon: const Icon(Icons.fingerprint), label: const Text('Use biometrics')) : const SizedBox.shrink()),
          ]),
        ))),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.onThemeChanged, super.key});
  final ValueChanged<bool> onThemeChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final database = LocalDatabase.instance;
  final searchController = TextEditingController();
  List<DiaryEntry> entries = [];
  bool loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final result = await database.listEntries(query: searchController.text);
    if (mounted) setState(() { entries = result; loading = false; });
  }

  Future<void> _newEntry() async {
    final now = DateTime.now();
    final entry = DiaryEntry(id: '${now.microsecondsSinceEpoch}-${Random().nextInt(9999)}', title: 'Untitled entry', content: '', createdAt: now, updatedAt: now);
    await database.saveEntry(entry);
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditorScreen(entry: entry)));
    _load();
  }

  Future<void> _delete(DiaryEntry entry) async {
    await database.deleteEntry(entry.id);
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Daire'), actions: [IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(onThemeChanged: widget.onThemeChanged))), icon: const Icon(Icons.settings_outlined))]),
        floatingActionButton: FloatingActionButton.extended(onPressed: _newEntry, icon: const Icon(Icons.edit), label: const Text('Write')),
        body: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: TextField(controller: searchController, onChanged: (_) => _load(), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search entries', border: OutlineInputBorder()))),
          Expanded(child: loading ? const Center(child: CircularProgressIndicator()) : entries.isEmpty ? const _EmptyState() : ListView.builder(padding: const EdgeInsets.only(bottom: 96), itemCount: entries.length, itemBuilder: (context, index) {
            final entry = entries[index];
            return Dismissible(key: ValueKey(entry.id), direction: DismissDirection.endToStart, onDismissed: (_) => _delete(entry), background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 24), child: const Icon(Icons.delete, color: Colors.white)), child: ListTile(leading: const CircleAvatar(child: Icon(Icons.book_outlined)), title: Text(entry.title.isEmpty ? 'Untitled entry' : entry.title, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Text('${DateFormat.yMMMd().add_jm().format(entry.updatedAt)}\n${entry.content.isEmpty ? 'Start writing...' : entry.content}', maxLines: 2, overflow: TextOverflow.ellipsis), onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => EditorScreen(entry: entry))); _load(); }));
          }))
        ]),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.menu_book_outlined, size: 64), const SizedBox(height: 12), Text('Your writing space is ready', style: Theme.of(context).textTheme.titleLarge), const SizedBox(height: 6), const Text('A private writing space that works offline.')] )));
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({required this.entry, super.key});
  final DiaryEntry entry;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final TextEditingController titleController;
  late final TextEditingController contentController;
  final database = LocalDatabase.instance;
  Timer? saveTimer;
  String? undoText;
  double panelHeight = 290;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(text: widget.entry.title);
    contentController = TextEditingController(text: widget.entry.content);
    contentController.addListener(_contentChanged);
  }

  void _contentChanged() {
    saveTimer?.cancel();
    saveTimer = Timer(const Duration(milliseconds: 500), _save);
  }

  Future<void> _save() async {
    final updated = DiaryEntry(id: widget.entry.id, title: titleController.text.trim().isEmpty ? 'Untitled entry' : titleController.text.trim(), content: contentController.text, createdAt: widget.entry.createdAt, updatedAt: DateTime.now());
    await database.saveEntry(updated);
  }

  @override
  void dispose() { saveTimer?.cancel(); titleController.dispose(); contentController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Write'), actions: [IconButton(tooltip: 'Check grammar offline', onPressed: () async { final result = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => HarperCheckScreen(initialText: contentController.text))); if (!mounted) return;
            if (result != null) {
              undoText = contentController.text;
              contentController.text = result;
              await _save();
            } }, icon: const Icon(Icons.spellcheck)), if (undoText != null) IconButton(onPressed: () { contentController.text = undoText!; undoText = null; setState(() {}); }, icon: const Icon(Icons.undo)), IconButton(onPressed: () async { await _save(); if (!context.mounted) return; Navigator.pop(context); }, icon: const Icon(Icons.check))]),
        body: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 4), child: TextField(controller: titleController, style: Theme.of(context).textTheme.titleLarge, decoration: const InputDecoration(hintText: 'Entry title', border: InputBorder.none))),
          Expanded(child: TextField(controller: contentController, expands: true, maxLines: null, textAlignVertical: TextAlignVertical.top, keyboardType: TextInputType.multiline, decoration: const InputDecoration(hintText: 'Begin your English writing...', border: InputBorder.none, contentPadding: EdgeInsets.all(16)))),
          GestureDetector(onVerticalDragUpdate: (details) => setState(() => panelHeight = (panelHeight - details.delta.dy).clamp(150, 480)), child: Container(height: 14, color: Theme.of(context).colorScheme.surfaceContainerHighest, child: const Icon(Icons.drag_handle))),
          SizedBox(height: panelHeight, child: const Padding(padding: EdgeInsets.all(16), child: Row(children: [Icon(Icons.offline_bolt_outlined), SizedBox(width: 8), Expanded(child: Text('Offline writing · Use the spellcheck button for grammar suggestions.'))]))),
        ]),
      );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({required this.onThemeChanged, super.key});
  final ValueChanged<bool> onThemeChanged;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final security = SecurityService();
  bool dark = false;

  Future<void> _setPin() async {
    final controller = TextEditingController();
    final pin = await showDialog<String>(context: context, builder: (_) => AlertDialog(title: const Text('Set app PIN'), content: TextField(controller: controller, keyboardType: TextInputType.number, obscureText: true, decoration: const InputDecoration(labelText: '4–8 digits')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Save'))]));
    if (pin != null && pin.length >= 4) { await security.setPin(pin); if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('App lock enabled'))); }
  }

  Future<void> _export() async {
    final entries = await LocalDatabase.instance.listEntries();
    final data = jsonEncode(entries.map((e) => e.toMap()).toList());
    await Share.share(data, subject: 'Daire export');
  }

  Future<void> _import() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (result == null || result.files.single.path == null) return;
    final decoded = jsonDecode(await File(result.files.single.path!).readAsString()) as List<dynamic>;
    for (final item in decoded.whereType<Map<String, dynamic>>()) {
      await LocalDatabase.instance.saveEntry(DiaryEntry.fromMap(item));
    }
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Entries imported')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Settings')), body: ListView(children: [
    SwitchListTile(title: const Text('Dark mode'), value: dark, onChanged: (value) { setState(() => dark = value); widget.onThemeChanged(value); }),
    ListTile(leading: const Icon(Icons.lock_outline), title: const Text('Set or change PIN'), subtitle: const Text('Protect the diary on this device'), onTap: _setPin),
    ListTile(leading: const Icon(Icons.upload_file), title: const Text('Export entries'), onTap: _export),
    ListTile(leading: const Icon(Icons.download), title: const Text('Import entries'), onTap: _import),
    const Divider(),
    const ListTile(title: Text('Privacy'), subtitle: Text('Diary entries stay on this device. No account or internet connection is required.')), 
  ]));
}

