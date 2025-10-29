import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/advanced_video_player_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Advanced Stream Player',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.red,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _cookieController = TextEditingController();
  final TextEditingController _refererController = TextEditingController();
  final TextEditingController _originController = TextEditingController();
  final TextEditingController _userAgentController = TextEditingController();
  final TextEditingController _drmLicenseController = TextEditingController();
  
  String _selectedDrmScheme = 'widevine';
  
  final List<Map<String, String>> sampleVideos = [
    {
      'name': 'Big Buck Bunny (MP4)',
      'url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
    },
    {
      'name': 'Sintel (HLS Adaptive)',
      'url': 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
    },
    {
      'name': 'Big Buck Bunny (DASH)',
      'url': 'https://dash.akamaized.net/akamai/bbb_30fps/bbb_30fps.mpd',
    },
  ];

  @override
  void dispose() {
    _urlController.dispose();
    _cookieController.dispose();
    _refererController.dispose();
    _originController.dispose();
    _userAgentController.dispose();
    _drmLicenseController.dispose();
    super.dispose();
  }

  void _playVideo() {
    final url = _urlController.text.trim();
    
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid URL')),
      );
      return;
    }

    final headers = <String, String>{};
    if (_cookieController.text.isNotEmpty) {
      headers['Cookie'] = _cookieController.text;
    }
    if (_refererController.text.isNotEmpty) {
      headers['Referer'] = _refererController.text;
    }
    if (_originController.text.isNotEmpty) {
      headers['Origin'] = _originController.text;
    }
    if (_userAgentController.text.isNotEmpty) {
      headers['User-Agent'] = _userAgentController.text;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdvancedVideoPlayerScreen(
          videoUrl: url,
          videoTitle: 'Network Stream',
          headers: headers.isNotEmpty ? headers : null,
          drmLicenseUrl: _drmLicenseController.text.isNotEmpty 
              ? _drmLicenseController.text 
              : null,
          drmScheme: _selectedDrmScheme,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Network Stream Player'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.red.shade700, Colors.red.shade900],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Icon(Icons.videocam, size: 48, color: Colors.white),
                  SizedBox(height: 12),
                  Text(
                    'Advanced Video Player',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Multi-format • DRM Support • Custom Headers',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            
            // Stream URL Section
            _buildSection(
              title: 'Media Stream URL',
              icon: Icons.link,
              child: TextField(
                controller: _urlController,
                decoration: InputDecoration(
                  hintText: 'https://example.com/video.m3u8',
                  prefixIcon: const Icon(Icons.play_circle_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.grey[850],
                ),
                keyboardType: TextInputType.url,
              ),
            ),
            
            // Headers Section
            _buildSection(
              title: 'Custom Headers (Optional)',
              icon: Icons.security,
              child: Column(
                children: [
                  _buildTextField(
                    controller: _cookieController,
                    label: 'Cookie Value',
                    hint: 'session=abc123; auth=xyz',
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _refererController,
                    label: 'Referer Value',
                    hint: 'https://example.com',
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _originController,
                    label: 'Origin Value',
                    hint: 'https://example.com',
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _userAgentController,
                    label: 'User-Agent',
                    hint: 'Default',
                  ),
                ],
              ),
            ),
            
            // DRM Section
            _buildSection(
              title: 'DRM Configuration (Optional)',
              icon: Icons.lock,
              child: Column(
                children: [
                  _buildTextField(
                    controller: _drmLicenseController,
                    label: 'DRM License URL',
                    hint: 'https://license-server.com/license',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[850],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[700]!),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedDrmScheme,
                        isExpanded: true,
                        dropdownColor: Colors.grey[850],
                        items: const [
                          DropdownMenuItem(
                            value: 'widevine',
                            child: Text('Widevine'),
                          ),
                          DropdownMenuItem(
                            value: 'playready',
                            child: Text('PlayReady'),
                          ),
                          DropdownMenuItem(
                            value: 'clearkey',
                            child: Text('ClearKey'),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedDrmScheme = value!;
                          });
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Play Button
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _playVideo,
              icon: const Icon(Icons.play_arrow, size: 28),
              label: const Text('Play Stream', style: TextStyle(fontSize: 18)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Sample Videos
            const Text(
              'Sample Videos',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...sampleVideos.map((video) => Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: Colors.grey[850],
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.red,
                  child: Icon(Icons.movie, color: Colors.white),
                ),
                title: Text(video['name']!),
                subtitle: Text(
                  video['url']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                ),
                trailing: const Icon(Icons.play_circle_outline, color: Colors.red),
                onTap: () {
                  _urlController.text = video['url']!;
                  _playVideo();
                },
              ),
            )),
            
            const SizedBox(height: 24),
            
            // Features List
            _buildSection(
              title: 'Player Features',
              icon: Icons.star,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFeature('Quality selector (Auto, 1080p, 720p, 480p, 360p)'),
                  _buildFeature('Multiple audio tracks'),
                  _buildFeature('Subtitle support'),
                  _buildFeature('Playback speed control'),
                  _buildFeature('Picture-in-Picture mode'),
                  _buildFeature('Screen orientation lock'),
                  _buildFeature('HLS & DASH adaptive streaming'),
                  _buildFeature('DRM support (Widevine, PlayReady)'),
                  _buildFeature('Custom HTTP headers'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Card(
      color: Colors.grey[900],
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.red, size: 24),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey[850],
      ),
    );
  }

  Widget _buildFeature(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.grey[300], fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
