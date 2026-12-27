import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(const ShopGuardApp());
}

class CameraConfig {
  CameraConfig({
    required this.id,
    required this.name,
    required this.rtspUrl,
  });

  final String id;
  String name;
  String rtspUrl;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'rtspUrl': rtspUrl,
      };

  factory CameraConfig.fromJson(Map<String, dynamic> json) => CameraConfig(
        id: json['id'] as String,
        name: json['name'] as String,
        rtspUrl: json['rtspUrl'] as String,
      );
}

class ShopGuardApp extends StatelessWidget {
  const ShopGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShopGuard AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF020617),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4F46E5),
          surface: Color(0xFF0F172A),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _storageKey = 'shopguard_cameras_v1';
  int _tabIndex = 0;
  bool _loading = true;
  List<CameraConfig> _cameras = [];

  @override
  void initState() {
    super.initState();
    _loadCameras();
  }

  Future<void> _loadCameras() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _cameras = decoded
          .map((e) => CameraConfig.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      // Pre-seed 3 slots for the 3 Prizor cameras
      _cameras = [
        CameraConfig(id: 'cam-1', name: 'Prizor Camera 1', rtspUrl: ''),
        CameraConfig(id: 'cam-2', name: 'Prizor Camera 2', rtspUrl: ''),
        CameraConfig(id: 'cam-3', name: 'Prizor Camera 3', rtspUrl: ''),
      ];
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveCameras() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_cameras.map((c) => c.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<void> _editCameraDialog({CameraConfig? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final urlCtrl = TextEditingController(text: existing?.rtspUrl ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: Text(existing == null ? 'Add Camera' : 'Configure ${existing.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Camera Name',
                  hintText: 'e.g., Main Entrance',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'RTSP Stream URL',
                  hintText: 'rtsp://admin:pass@192.168.1.100:554/...',
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Common templates (replace IP, user, pass):',
                style: TextStyle(fontSize: 11, color: Colors.white54),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Ch1 Sub', style: TextStyle(fontSize: 10)),
                    onPressed: () {
                      urlCtrl.text =
                          'rtsp://admin:PASSWORD@192.168.1.100:554/Streaming/Channels/102';
                    },
                  ),
                  ActionChip(
                    label: const Text('Dahua Ch1', style: TextStyle(fontSize: 10)),
                    onPressed: () {
                      urlCtrl.text =
                          'rtsp://admin:PASSWORD@192.168.1.100:554/cam/realmonitor?channel=1&subtype=1';
                    },
                  ),
                  ActionChip(
                    label: const Text('Generic', style: TextStyle(fontSize: 10)),
                    onPressed: () {
                      urlCtrl.text =
                          'rtsp://admin:PASSWORD@192.168.1.100:554/stream1';
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final name = nameCtrl.text.trim().isEmpty
          ? 'Camera ${_cameras.length + 1}'
          : nameCtrl.text.trim();
      final url = urlCtrl.text.trim();
      setState(() {
        if (existing != null) {
          existing.name = name;
          existing.rtspUrl = url;
        } else {
          _cameras.add(CameraConfig(
            id: 'cam-${DateTime.now().millisecondsSinceEpoch}',
            name: name,
            rtspUrl: url,
          ));
        }
      });
      await _saveCameras();
    }
  }

  Future<void> _deleteCamera(CameraConfig cam) async {
    setState(() => _cameras.removeWhere((c) => c.id == cam.id));
    await _saveCameras();
  }

  @override
  Widget build(BuildContext context) {
    final configuredCount =
        _cameras.where((c) => c.rtspUrl.trim().isNotEmpty).length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF020617),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF4F46E5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.videocam_rounded, size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ShopGuard AI',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Text(
                  '$configuredCount / ${_cameras.length} direct RTSP configured',
                  style: const TextStyle(fontSize: 11, color: Colors.white54),
                ),
              ],
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _tabIndex == 0
              ? _buildLiveView()
              : _buildCamerasTab(),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF0F172A),
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.live_tv_rounded),
            label: 'Live CCTV',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_input_antenna_rounded),
            label: 'Cameras',
          ),
        ],
      ),
    );
  }

  Widget _buildLiveView() {
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: _cameras.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, idx) {
        final cam = _cameras[idx];
        if (cam.rtspUrl.trim().isEmpty) {
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cam.name,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    const Text('No RTSP URL set yet',
                        style: TextStyle(fontSize: 12, color: Colors.white54)),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () => _editCameraDialog(existing: cam),
                  icon: const Icon(Icons.add_link, size: 16),
                  label: const Text('Set URL'),
                ),
              ],
            ),
          );
        }
        return RtspCameraCard(
          key: ValueKey('${cam.id}-${cam.rtspUrl}'),
          camera: cam,
          onEdit: () => _editCameraDialog(existing: cam),
        );
      },
    );
  }

  Widget _buildCamerasTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.indigoAccent.withOpacity(0.4)),
          ),
          child: const Text(
            'Direct RTSP Mode: Connect your phone to the same Wi-Fi network as your Prizor DVR/NVR or cameras. Enter each camera\'s rtsp:// URL below.',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ),
        ..._cameras.map(
          (cam) => Card(
            color: const Color(0xFF0F172A),
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: Icon(
                Icons.videocam,
                color: cam.rtspUrl.trim().isNotEmpty
                    ? Colors.emeraldAccent
                    : Colors.white38,
              ),
              title: Text(cam.name),
              subtitle: Text(
                cam.rtspUrl.trim().isEmpty
                    ? 'Tap Edit to paste rtsp:// URL'
                    : cam.rtspUrl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Colors.white54),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, size: 18),
                    onPressed: () => _editCameraDialog(existing: cam),
                  ),
                  if (_cameras.length > 1)
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          size: 18, color: Colors.redAccent),
                      onPressed: () => _deleteCamera(cam),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: () => _editCameraDialog(),
          icon: const Icon(Icons.add),
          label: const Text('Add Another Camera'),
        ),
      ],
    );
  }
}

class RtspCameraCard extends StatefulWidget {
  const RtspCameraCard({
    super.key,
    required this.camera,
    required this.onEdit,
  });

  final CameraConfig camera;
  final VoidCallback onEdit;

  @override
  State<RtspCameraCard> createState() => _RtspCameraCardState();
}

class _RtspCameraCardState extends State<RtspCameraCard> {
  late final Player _player;
  late final VideoController _controller;
  String? _errorText;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player = Player();
    _controller = VideoController(_player);
    _player.stream.playing.listen((p) {
      if (mounted) setState(() => _playing = p);
    });
    _player.stream.error.listen((err) {
      if (mounted && err.isNotEmpty) setState(() => _errorText = err);
    });
    _connect();
  }

  Future<void> _connect() async {
    setState(() => _errorText = null);
    try {
      await _player.open(Media(widget.camera.rtspUrl), play: true);
    } catch (e) {
      if (mounted) setState(() => _errorText = e.toString());
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _openFullscreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            title: Text(widget.camera.name),
          ),
          body: Center(
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Video(controller: _controller),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          GestureDetector(
            onTap: _openFullscreen,
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Video(controller: _controller),
                  if (_errorText != null)
                    Container(
                      color: Colors.black87,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.redAccent),
                          const SizedBox(height: 6),
                          Text(
                            'Connection failed: $_errorText',
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _errorText != null
                        ? Colors.redAccent
                        : _playing
                            ? Colors.greenAccent
                            : Colors.amberAccent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.camera.name,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'Reconnect',
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: _connect,
                ),
                IconButton(
                  tooltip: 'Edit URL',
                  icon: const Icon(Icons.edit, size: 18),
                  onPressed: widget.onEdit,
                ),
                IconButton(
                  tooltip: 'Fullscreen',
                  icon: const Icon(Icons.fullscreen, size: 20),
                  onPressed: _openFullscreen,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
