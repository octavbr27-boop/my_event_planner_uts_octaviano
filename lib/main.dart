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
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> events = [];
  File? _imageFile;
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/events.json');
    if (file.existsSync()) {
      final content = await file.readAsString();
      setState(() {
        events = List<Map<String, dynamic>>.from(jsonDecode(content));
      });
    }
  }

  Future<void> _saveEvents() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/events.json');
    await file.writeAsString(jsonEncode(events));
  }

  void _addEvent(Map<String, dynamic> event) {
    setState(() {
      events.add(event);
    });
    _saveEvents();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Event berhasil disimpan!')),
    );
  }

  void _deleteEvent(int index) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Hapus Event'),
        content: Text('Yakin ingin menghapus event ini?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Batal')),
          TextButton(
            onPressed: () {
              setState(() {
                events.removeAt(index);
              });
              _saveEvents();
              Navigator.pop(context);
            },
            child: Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.camera);
    if (picked != null) {
      setState(() {
        _imageFile = File(picked.path);
      });
    }
  }

  Future<void> _pickVideo() async {
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (picked != null) {
      _videoController = VideoPlayerController.file(File(picked.path))
        ..initialize().then((_) {
          setState(() {});
          _videoController!.play();
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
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
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Daftar Event
            ListView.builder(
              itemCount: events.length,
              itemBuilder: (context, index) {
                final event = events[index];
                return Card(
                  margin: EdgeInsets.all(10),
                  child: ListTile(
                    title: Text(event['title'] ?? ''),
                    subtitle: Text("${event['date']} - ${event['time']}"),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'hapus') _deleteEvent(index);
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Tab 2: Tambah Event
            EventForm(onSave: _addEvent),

            // Tab 3: Media
            SingleChildScrollView(
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: _pickImage,
                    child: Text('Ambil Foto Event'),
                  ),
                  if (_imageFile != null)
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Image.file(_imageFile!, height: 200),
                    ),
                  ElevatedButton(
                    onPressed: _pickVideo,
                    child: Text('Pilih Video Promosi'),
                  ),
                  if (_videoController != null && _videoController!.value.isInitialized)
                    AspectRatio(
                      aspectRatio: _videoController!.value.aspectRatio,
                      child: VideoPlayer(_videoController!),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EventForm extends StatefulWidget {
  final Function(Map<String, dynamic>) onSave;

  EventForm({required this.onSave});

  @override
  _EventFormState createState() => _EventFormState();
}

class _EventFormState extends State<EventForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _selectedCategory = 'Seminar';
  final List<String> _categories = ['Seminar', 'Ulang Tahun', 'Kampus', 'Lainnya'];

  void _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  void _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time != null) setState(() => _selectedTime = time);
  }

  void _saveEvent() {
    if (_formKey.currentState!.validate() &&
        _selectedDate != null &&
        _selectedTime != null) {
      final event = {
        'title': _titleController.text,
        'date': "${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}",
        'time': _selectedTime!.format(context),
        'category': _selectedCategory,
      };
      widget.onSave(event);
      _titleController.clear();
      _selectedDate = null;
      _selectedTime = null;
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lengkapi semua data!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: ListView(
          children: [
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(labelText: 'Nama Event'),
              validator: (value) =>
                  value == null || value.isEmpty ? 'Wajib diisi' : null,
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                      _selectedDate == null
                          ? 'Pilih tanggal'
                          : 'Tanggal: ${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                      style: TextStyle(fontSize: 16)),
                ),
                IconButton(onPressed: _pickDate, icon: Icon(Icons.calendar_today)),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                      _selectedTime == null
                          ? 'Pilih waktu'
                          : 'Waktu: ${_selectedTime!.format(context)}',
                      style: TextStyle(fontSize: 16)),
                ),
                IconButton(onPressed: _pickTime, icon: Icon(Icons.access_time)),
              ],
            ),
            DropdownButtonFormField(
              decoration: InputDecoration(labelText: 'Kategori'),
              value: _selectedCategory,
              items: _categories
                  .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                  .toList(),
              onChanged: (val) => setState(() => _selectedCategory = val!),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saveEvent,
              child: Text('Simpan Event'),
            ),
          ],
        ),
      ),
    );
  }
}
