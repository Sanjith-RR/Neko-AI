import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:flutter_tts/flutter_tts.dart';
import 'voice_service.dart';

class VoiceDiscoveryPage extends StatefulWidget {
  const VoiceDiscoveryPage({super.key});

  @override
  State<VoiceDiscoveryPage> createState() => _VoiceDiscoveryPageState();
}

class _VoiceDiscoveryPageState extends State<VoiceDiscoveryPage> {
  final FlutterTts flutterTts = FlutterTts();
  final NekoVoiceService _voiceService = NekoVoiceService();
  List<dynamic> voices = [];
  
  List<Map<String, String>> availableOfflineVoices = [];
  
  final List<Map<String, String>> offlineVoices = [
    {"name": "AvaNeural", "model": "avaneural", "type": "Offline Neural"},
    {"name": "MassieNeural", "model": "masssieneural", "type": "Offline Neural"},
  ];

  @override
  void initState() {
    super.initState();
    _loadVoices();
    _checkOfflineVoices();
  }

  Future<void> _checkOfflineVoices() async {
    try {
      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifestMap = json.decode(manifestContent);
      
      setState(() {
        availableOfflineVoices = offlineVoices.where((voice) {
          final path = "assets/voices/${voice["model"]}.onnx";
          return manifestMap.containsKey(path);
        }).toList();
      });
    } catch (e) {
      debugPrint("Error loading AssetManifest: $e");
    }
  }

  Future<void> _loadVoices() async {
    final dynamic availableVoices = await flutterTts.getVoices;
    if (availableVoices != null) {
      setState(() {
        voices = List<dynamic>.from(availableVoices);
      });
    }
  }

  Future<void> _testSystemVoice(Map<String, dynamic> voice) async {
    await _voiceService.useSystemVoice();
    await flutterTts.setVoice(Map<String, String>.from(voice.map((key, value) => MapEntry(key, value.toString()))));
    await _voiceService.speak("Hey boss! I am testing this local system voice, desu!");
  }

  Future<void> _testOfflineVoice(Map<String, String> voice) async {
    await _voiceService.useOfflineVoice(voice["model"]!);
    await _voiceService.speak("Hey boss! Testing the high quality ${voice["name"]}, desu! ✨");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Voice Hub"),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadVoices)
        ],
      ),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text("Offline Neural Voices (Bundled)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          availableOfflineVoices.isEmpty
              ? const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text("No offline voices found in assets.", style: TextStyle(color: Colors.grey)),
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final voice = availableOfflineVoices[index];
                      return ListTile(
                        leading: const Icon(Icons.psychology, color: Colors.pinkAccent),
                        title: Text(voice["name"]!),
                        subtitle: Text(voice["type"]!),
                        trailing: const Icon(Icons.play_arrow),
                        onTap: () => _testOfflineVoice(voice),
                      );
                    },
                    childCount: availableOfflineVoices.length,
                  ),
                ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Text("System Voices", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          voices.isEmpty
              ? const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()))
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final voice = Map<String, dynamic>.from(voices[index]);
                      return ListTile(
                        leading: const Icon(Icons.android, color: Colors.green),
                        title: Text(voice["name"] ?? "Unknown"),
                        subtitle: Text("Locale: ${voice["locale"]}"),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.play_arrow),
                              onPressed: () => _testSystemVoice(voice),
                            ),
                            IconButton(
                              icon: const Icon(Icons.check_circle_outline),
                              onPressed: () => _selectSystemVoice(voice),
                            ),
                          ],
                        ),
                      );
                    },
                    childCount: voices.length,
                  ),
                ),
        ],
      ),
    );
  }
}
