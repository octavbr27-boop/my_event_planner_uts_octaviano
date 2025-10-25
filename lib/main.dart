import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

void main() {
  runApp(MyEventPlannerApp());
}

class MyEventPlannerApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Event Planner',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
      ),
      home: HomePage(),
    );
  }
}

class EventItem {
  String id;
  String title;
  String description;
  String category;
  DateTime dateTime;
  String? imagePath;
  String? videoPath;

  EventItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.dateTime,
    this.imagePath,
    this.videoPath,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'dateTime': dateTime.toIso8601String(),
        'imagePath': imagePath,
        'videoPath': videoPath,
      };

  static EventItem fromJson(Map<String, dynamic> j) => EventItem(
        id: j['id'],
        title: j['title'],
        description: j['description'],
        category: j['category'],
        dateTime: DateTime.parse(j['dateTime']),
        imagePath: j['imagePath'],
        videoPath: j['videoPath'],
      );
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<EventItem> _events = [];
  final _picker = ImagePicker();
  late Directory _appDir;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initStorage();
    _tabController = TabController(length: 3, vsync: this);
  }

  Future<void> _initStorage() async {
    _appDir = await getApplicationDocumentsDirectory();
    await _loadEvents();
    setState(() { _loading = false; });
  }

  Future<File> get _localFile async {
    final path = '${_appDir.path}/events.json';
    return File(path);
  }

  Future<void> _loadEvents() async {
    try {
      final f = await _localFile;
      if (await f.exists()) {
        final content = await f.readAsString();
        final List<dynamic> data = json.decode(content);
        _events = data.map((e) => EventItem.fromJson(e)).toList();
      } else {
        _events = [];
      }
    } catch (e) {
      _events = [];
    }
    setState(() {});
  }

  Future<void> _saveEvents() async {
    final f = await _localFile;
    final encoded = json.encode(_events.map((e) => e.toJson()).toList());
    await f.writeAsString(encoded);
  }

  void _addOrEditEvent({EventItem? existing}) {
    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: EventForm(
          existing: existing,
          onSave: (event) async {
            if (existing != null) {
              final idx = _events.indexWhere((e) => e.id == existing.id);
              if (idx != -1) _events[idx] = event;
            } else {
              _events.insert(0, event);
            }
            await _saveEvents();
            setState(() {});
            Navigator.of(ctx).pop();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Event saved')));
          },
          appDir: _appDir,
        ),
      ),
    );
  }

  void _deleteEvent(EventItem ev) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Hapus event?'),
        content: Text('Anda yakin ingin menghapus "${ev.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text('Hapus')),
        ],
      ),
    );
    if (confirmed == true) {
      _events.removeWhere((e) => e.id == ev.id);
      await _saveEvents();
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Event dihapus')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Event Planner'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'Daftar Event'),
            Tab(text: 'Tambah Event'),
            Tab(text: 'Media'),
          ],
        ),
      ),
      body: _loading ? Center(child: CircularProgressIndicator()) : TabBarView(
        controller: _tabController,
        children: [
          // Daftar Event
          SafeArea(
            child: _events.isEmpty ? Center(child: Text('Belum ada event.')) :
            ListView.builder(
              itemCount: _events.length,
              itemBuilder: (ctx, i) {
                final e = _events[i];
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: e.imagePath != null ? Image.file(File(e.imagePath!), width: 56, fit: BoxFit.cover) : null,
                    title: Text(e.title),
                    subtitle: Text('${e.category} • ${e.dateTime.toLocal().toString().split(".")[0]}'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit') _addOrEditEvent(existing: e);
                        if (v == 'delete') _deleteEvent(e);
                      },
                      itemBuilder: (c) => [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Hapus')),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailPage(event: e)));
                    },
                  ),
                );
              },
            ),
          ),
          // Tambah Event (quick access)
          SafeArea(
            child: Center(
              child: ElevatedButton.icon(
                icon: Icon(Icons.add),
                label: Text('Buat Event Baru'),
                onPressed: () => _addOrEditEvent(),
              ),
            ),
          ),
          // Media tab: show images and videos saved
          SafeArea(
            child: ListView(
              children: [
                Padding(padding: EdgeInsets.all(12), child: Text('Media dari event', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                ..._events.map((e) => ListTile(
                  title: Text(e.title),
                  subtitle: Text(e.category),
                  leading: e.imagePath != null ? Image.file(File(e.imagePath!), width: 56, fit: BoxFit.cover) : null,
                  trailing: e.videoPath != null ? Icon(Icons.videocam) : null,
                  onTap: () {
                    if (e.videoPath != null) {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerPage(path: e.videoPath!)));
                    } else if (e.imagePath != null) {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ImagePage(path: e.imagePath!)));
                    }
                  },
                )).toList()
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.add),
        onPressed: () => _addOrEditEvent(),
      ),
    );
  }
}

class EventForm extends StatefulWidget {
  final EventItem? existing;
  final Function(EventItem) onSave;
  final Directory appDir;
  EventForm({this.existing, required this.onSave, required this.appDir});

  @override
  _EventFormState createState() => _EventFormState();
}

class _EventFormState extends State<EventForm> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _category = 'Seminar';
  DateTime _dateTime = DateTime.now();
  XFile? _pickedImage;
  XFile? _pickedVideo;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final e = widget.existing!;
      _titleCtrl.text = e.title;
      _descCtrl.text = e.description;
      _category = e.category;
      _dateTime = e.dateTime;
      if (e.imagePath != null) _pickedImage = XFile(e.imagePath!);
      if (e.videoPath != null) _pickedVideo = XFile(e.videoPath!);
    }
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.camera);
    if (picked != null) setState(() => _pickedImage = picked);
  }

  Future<void> _pickVideo() async {
    final picked = await _picker.pickVideo(source: ImageSource.camera);
    if (picked != null) setState(() => _pickedVideo = picked);
  }

  Future<String> _savePickedFile(XFile f, String prefix) async {
    final ext = f.path.split('.').last;
    final name = '${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final dest = File('${widget.appDir.path}/$name');
    await dest.writeAsBytes(await f.readAsBytes());
    return dest.path;
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Judul wajib diisi')));
      return;
    }
    String? img;
    String? vid;
    if (_pickedImage != null && !_pickedImage!.path.startsWith(widget.appDir.path)) {
      img = await _savePickedFile(_pickedImage!, 'img');
    } else if (_pickedImage != null) {
      img = _pickedImage!.path;
    }
    if (_pickedVideo != null && !_pickedVideo!.path.startsWith(widget.appDir.path)) {
      vid = await _savePickedFile(_pickedVideo!, 'vid');
    } else if (_pickedVideo != null) {
      vid = _pickedVideo!.path;
    }

    final id = widget.existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString();
    final ev = EventItem(
      id: id,
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      category: _category,
      dateTime: _dateTime,
      imagePath: img ?? widget.existing?.imagePath,
      videoPath: vid ?? widget.existing?.videoPath,
    );
    widget.onSave(ev);
  }

  Future<void> _pickDateTime() async {
    final d = await showDatePicker(context: context, initialDate: _dateTime, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (d == null) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_dateTime));
    if (t == null) return;
    setState(() {
      _dateTime = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.existing == null ? 'Tambah Event' : 'Edit Event', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            TextField(controller: _titleCtrl, decoration: InputDecoration(labelText: 'Judul')),
            TextField(controller: _descCtrl, decoration: InputDecoration(labelText: 'Deskripsi'), maxLines: 3),
            DropdownButtonFormField<String>(
              value: _category,
              items: ['Seminar', 'Ulang Tahun', 'Kegiatan Kampus', 'Workshop'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _category = v ?? _category),
              decoration: InputDecoration(labelText: 'Kategori'),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Text('Waktu: ${_dateTime.toLocal().toString().split(".")[0]}')),
                TextButton(onPressed: _pickDateTime, child: Text('Pilih'))
              ],
            ),
            SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton.icon(onPressed: _pickImage, icon: Icon(Icons.camera_alt), label: Text('Ambil Foto')),
                SizedBox(width: 8),
                ElevatedButton.icon(onPressed: _pickVideo, icon: Icon(Icons.videocam), label: Text('Rekam Video')),
              ],
            ),
            if (_pickedImage != null) Padding(padding: EdgeInsets.only(top:8), child: Image.file(File(_pickedImage!.path), height: 120)),
            if (_pickedVideo != null) Padding(padding: EdgeInsets.only(top:8), child: Text('Video siap: ${_pickedVideo!.path.split('/').last}')),
            SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: ElevatedButton(onPressed: _submit, child: Text('Simpan'))),
              ],
            ),
            SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class EventDetailPage extends StatelessWidget {
  final EventItem event;
  EventDetailPage({required this.event});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(event.title),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Column(
            children: [
              if (event.imagePath != null) Image.file(File(event.imagePath!)),
              SizedBox(height: 8),
              Text(event.description),
              SizedBox(height: 8),
              Text('Kategori: ${event.category}'),
              SizedBox(height: 8),
              Text('Waktu: ${event.dateTime.toLocal().toString().split(".")[0]}'),
              if (event.videoPath != null) ElevatedButton.icon(
                icon: Icon(Icons.play_arrow),
                label: Text('Play Video'),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerPage(path: event.videoPath!)));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ImagePage extends StatelessWidget {
  final String path;
  ImagePage({required this.path});
  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('Foto')), body: Center(child: Image.file(File(path))));
  }
}

class VideoPlayerPage extends StatefulWidget {
  final String path;
  VideoPlayerPage({required this.path});

  @override
  _VideoPlayerPageState createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  VideoPlayerController? _controller;
  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(File(widget.path))
      ..initialize().then((_) { setState(() {}); _controller!.play(); });
  }
  @override
  void dispose() { _controller?.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text('Video')), body: Center(
      child: _controller != null && _controller!.value.isInitialized
        ? AspectRatio(aspectRatio: _controller!.value.aspectRatio, child: VideoPlayer(_controller!))
        : CircularProgressIndicator(),
    ));
  }
}
