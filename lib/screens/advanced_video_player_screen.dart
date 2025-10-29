import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AdvancedVideoPlayerScreen extends StatefulWidget {
  final String videoUrl;
  final String videoTitle;
  final Map<String, String>? headers;
  final String? drmLicenseUrl;
  final String? drmScheme;

  const AdvancedVideoPlayerScreen({
    super.key,
    required this.videoUrl,
    required this.videoTitle,
    this.headers,
    this.drmLicenseUrl,
    this.drmScheme,
  });

  @override
  State<AdvancedVideoPlayerScreen> createState() =>
      _AdvancedVideoPlayerScreenState();
}

class _AdvancedVideoPlayerScreenState extends State<AdvancedVideoPlayerScreen> {
  static const platform = MethodChannel('com.example.advanced_player/player');

  bool _isPlaying = false;
  bool _isLoading = true;
  bool _showControls = true;
  bool _isInPipMode = false;
  bool _isOrientationLocked = false;
  String _currentPosition = "00:00";
  String _duration = "00:00";
  double _progress = 0.0;

  // Quality and track info
  List<Map<String, dynamic>> _availableQualities = [];
  List<Map<String, dynamic>> _availableAudioTracks = [];
  List<Map<String, dynamic>> _availableSubtitles = [];
  String _selectedQuality = "Auto";
  String _selectedAudioTrack = "Auto";
  String _selectedSubtitle = "None";

  @override
  void initState() {
    super.initState();
    _setupMethodCallHandler();
    _initializePlayer();
  }

  void _setupMethodCallHandler() {
    platform.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onPlaybackStateChanged':
          setState(() {
            _isPlaying = call.arguments['isPlaying'];
            _isLoading = call.arguments['isLoading'];
          });
          break;
        case 'onProgressUpdate':
          setState(() {
            _currentPosition = call.arguments['currentPosition'];
            _duration = call.arguments['duration'];
            _progress = call.arguments['progress'];
          });
          break;
        case 'onPipModeChanged':
          setState(() {
            _isInPipMode = call.arguments['isInPipMode'];
          });
          break;
        case 'onTracksAvailable':
          setState(() {
            _availableQualities = List<Map<String, dynamic>>.from(
              call.arguments['qualities'] ?? [],
            );
            _availableAudioTracks = List<Map<String, dynamic>>.from(
              call.arguments['audioTracks'] ?? [],
            );
            _availableSubtitles = List<Map<String, dynamic>>.from(
              call.arguments['subtitles'] ?? [],
            );
          });
          break;
        case 'onError':
          _showError(call.arguments['error']);
          break;
      }
    });
  }

  Future<void> _initializePlayer() async {
    try {
      await platform.invokeMethod('initializePlayer', {
        'url': widget.videoUrl,
        'title': widget.videoTitle,
        'headers': widget.headers,
        'drmLicenseUrl': widget.drmLicenseUrl,
        'drmScheme': widget.drmScheme ?? 'widevine',
      });
    } on PlatformException catch (e) {
      _showError("Failed to initialize player: ${e.message}");
    }
  }

  Future<void> _togglePlayPause() async {
    try {
      await platform.invokeMethod('playPause');
    } on PlatformException catch (e) {
      _showError("Failed to play/pause: ${e.message}");
    }
  }

  Future<void> _seekTo(double position) async {
    try {
      await platform.invokeMethod('seekTo', {'position': position});
    } on PlatformException catch (e) {
      _showError("Failed to seek: ${e.message}");
    }
  }

  Future<void> _skipSeconds(int seconds) async {
    try {
      await platform.invokeMethod('skip', {'seconds': seconds});
    } on PlatformException catch (e) {
      _showError("Failed to skip: ${e.message}");
    }
  }

  Future<void> _setPlaybackSpeed(double speed) async {
    try {
      await platform.invokeMethod('setPlaybackSpeed', {'speed': speed});
      Navigator.pop(context);
    } on PlatformException catch (e) {
      _showError("Failed to set speed: ${e.message}");
    }
  }

  Future<void> _setQuality(String quality, int trackIndex) async {
    try {
      await platform.invokeMethod('setVideoQuality', {
        'trackIndex': trackIndex,
      });
      setState(() => _selectedQuality = quality);
      Navigator.pop(context);
    } on PlatformException catch (e) {
      _showError("Failed to set quality: ${e.message}");
    }
  }

  Future<void> _setAudioTrack(String language, int trackIndex) async {
    try {
      await platform.invokeMethod('setAudioTrack', {'trackIndex': trackIndex});
      setState(() => _selectedAudioTrack = language);
      Navigator.pop(context);
    } on PlatformException catch (e) {
      _showError("Failed to set audio track: ${e.message}");
    }
  }

  Future<void> _setSubtitle(String subtitle, int trackIndex) async {
    try {
      await platform.invokeMethod('setSubtitle', {'trackIndex': trackIndex});
      setState(() => _selectedSubtitle = subtitle);
      Navigator.pop(context);
    } on PlatformException catch (e) {
      _showError("Failed to set subtitle: ${e.message}");
    }
  }

  Future<void> _enterPipMode() async {
    try {
      final result = await platform.invokeMethod('enterPipMode');
      if (result == false) {
        _showError('PiP mode requires Android 8.0 or higher');
      }
    } on PlatformException catch (e) {
      _showError("Failed to enter PiP mode: ${e.message}");
    }
  }

  void _toggleOrientationLock() {
    setState(() {
      _isOrientationLocked = !_isOrientationLocked;
    });

    if (_isOrientationLocked) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft]);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  Future<void> _releasePlayer() async {
    try {
      await platform.invokeMethod('releasePlayer');
    } on PlatformException catch (e) {
      debugPrint("Failed to release player: ${e.message}");
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    _releasePlayer();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _showControls
          ? AppBar(
              backgroundColor: Colors.black.withOpacity(0.7),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.videoTitle,
                    style: const TextStyle(fontSize: 16),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    _selectedQuality,
                    style: TextStyle(fontSize: 12, color: Colors.yellow[700]),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    _isOrientationLocked
                        ? Icons.screen_lock_rotation
                        : Icons.screen_rotation,
                  ),
                  onPressed: _toggleOrientationLock,
                  tooltip: 'Lock Rotation',
                ),
                IconButton(
                  icon: const Icon(Icons.picture_in_picture_alt),
                  onPressed: _enterPipMode,
                  tooltip: 'PiP Mode',
                ),
              ],
            )
          : null,
      body: GestureDetector(
        onTap: () {
          setState(() {
            _showControls = !_showControls;
          });
        },
        child: Stack(
          children: [
            // Video Player View
            Center(
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: const AndroidView(
                  viewType: 'advanced_exoplayer_view',
                  creationParamsCodec: StandardMessageCodec(),
                ),
              ),
            ),

            // Loading Indicator
            if (_isLoading)
              Container(
                color: Colors.black54,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),

            // Controls Overlay
            if (_showControls && !_isLoading) _buildControlsOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsOverlay() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.7),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withOpacity(0.7),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const SizedBox(height: 56), // AppBar space
          // Center Controls
          Expanded(
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildControlButton(
                    Icons.replay_5,
                    () => _skipSeconds(-5),
                    size: 50,
                  ),
                  const SizedBox(width: 30),
                  _buildControlButton(
                    _isPlaying ? Icons.pause : Icons.play_arrow,
                    _togglePlayPause,
                    size: 70,
                  ),
                  const SizedBox(width: 30),
                  _buildControlButton(
                    Icons.forward_5,
                    () => _skipSeconds(5),
                    size: 50,
                  ),
                ],
              ),
            ),
          ),

          // Bottom Controls
          _buildBottomControls(),
        ],
      ),
    );
  }

  Widget _buildControlButton(
    IconData icon,
    VoidCallback onPressed, {
    double size = 40,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon, size: size),
        color: Colors.white,
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          // Progress Bar
          Row(
            children: [
              Text(
                _currentPosition,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 12,
                    ),
                  ),
                  child: Slider(
                    value: _progress,
                    min: 0.0,
                    max: 1.0,
                    activeColor: Colors.red,
                    inactiveColor: Colors.white30,
                    onChanged: (value) {
                      _seekTo(value);
                    },
                  ),
                ),
              ),
              Text(
                _duration,
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),

          // Control Buttons Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildBottomButton(
                Icons.high_quality,
                _selectedQuality,
                () => _showQualitySelector(),
              ),
              _buildBottomButton(
                Icons.audiotrack,
                _selectedAudioTrack,
                () => _showAudioTrackSelector(),
              ),
              _buildBottomButton(
                Icons.closed_caption,
                _selectedSubtitle,
                () => _showSubtitleSelector(),
              ),
              _buildBottomButton(
                Icons.speed,
                '1.0x',
                () => _showSpeedSelector(),
              ),
              _buildBottomButton(Icons.fullscreen, 'Fit', () {
                // Toggle fullscreen
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton(
    IconData icon,
    String label,
    VoidCallback onPressed,
  ) {
    return InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 10),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void _showQualitySelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildSelectorSheet(
        title: 'Video Quality',
        items: [
          {'name': 'Auto', 'index': -1},
          ..._availableQualities,
        ],
        selectedItem: _selectedQuality,
        onSelect: (item) => _setQuality(item['name'], item['index']),
      ),
    );
  }

  void _showAudioTrackSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildSelectorSheet(
        title: 'Audio Track',
        items: [
          {'name': 'Auto', 'index': -1},
          ..._availableAudioTracks,
        ],
        selectedItem: _selectedAudioTrack,
        onSelect: (item) => _setAudioTrack(item['name'], item['index']),
      ),
    );
  }

  void _showSubtitleSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildSelectorSheet(
        title: 'Subtitles',
        items: [
          {'name': 'None', 'index': -1},
          ..._availableSubtitles,
        ],
        selectedItem: _selectedSubtitle,
        onSelect: (item) => _setSubtitle(item['name'], item['index']),
      ),
    );
  }

  void _showSpeedSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildSelectorSheet(
        title: 'Playback Speed',
        items: [
          {'name': '0.25x', 'value': 0.25},
          {'name': '0.5x', 'value': 0.5},
          {'name': '0.75x', 'value': 0.75},
          {'name': 'Normal', 'value': 1.0},
          {'name': '1.25x', 'value': 1.25},
          {'name': '1.5x', 'value': 1.5},
          {'name': '1.75x', 'value': 1.75},
          {'name': '2.0x', 'value': 2.0},
        ],
        selectedItem: '1.0x',
        onSelect: (item) => _setPlaybackSpeed(item['value']),
      ),
    );
  }

  Widget _buildSelectorSheet({
    required String title,
    required List<Map<String, dynamic>> items,
    required String selectedItem,
    required Function(Map<String, dynamic>) onSelect,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...items.map((item) {
            final isSelected = item['name'] == selectedItem;
            return ListTile(
              title: Text(
                item['name'],
                style: TextStyle(
                  color: isSelected ? Colors.blue : Colors.white,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              trailing: isSelected
                  ? const Icon(Icons.check_circle, color: Colors.blue)
                  : null,
              onTap: () => onSelect(item),
            );
          }).toList(),
        ],
      ),
    );
  }
}
