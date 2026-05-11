import 'package:flutter_tts/flutter_tts.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'wav_utils.dart';

enum VoiceType { system, offlineNeural }

class NekoVoiceService {
  static final NekoVoiceService _instance = NekoVoiceService._internal();
  factory NekoVoiceService() => _instance;
  NekoVoiceService._internal();

  final FlutterTts _flutterTts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer();
  sherpa.OfflineTts? _sherpaTts;
  
  bool _isSystemInitialized = false;
  VoiceType _currentType = VoiceType.system;
  String _currentModel = "avaneural";
  Map<String, String>? _savedSystemVoice;

  Future<void> _initSystem() async {
    if (_isSystemInitialized) return;
    
    final prefs = await SharedPreferences.getInstance();
    final savedVoiceJson = prefs.getString('selected_system_voice');
    if (savedVoiceJson != null) {
      _savedSystemVoice = Map<String, String>.from(jsonDecode(savedVoiceJson));
      await _flutterTts.setVoice(_savedSystemVoice!);
    }

    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.2);
    _isSystemInitialized = true;
  }

  Future<void> saveSystemVoice(Map<String, String> voice) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_system_voice', jsonEncode(voice));
    _savedSystemVoice = voice;
    await _flutterTts.setVoice(voice);
  }

  Future<void> useOfflineVoice(String modelName) async {
    _currentType = VoiceType.offlineNeural;
    _currentModel = modelName;
    await _initSherpa(modelName);
  }

  Future<void> useSystemVoice() async {
    _currentType = VoiceType.system;
    await _initSystem();
  }

  Future<void> _initSherpa(String modelName) async {
    try {
      final modelPath = await _copyAssetToLocal("assets/voices/$modelName.onnx");
      final tokensPath = await _copyAssetToLocal("assets/voices/tokens.txt");
      
      final config = sherpa.OfflineTtsConfig(
        model: sherpa.OfflineTtsModelConfig(
          vits: sherpa.OfflineTtsVitsModelConfig(
            model: modelPath,
            tokens: tokensPath,
          ),
          numThreads: 4,
          debug: kDebugMode,
        ),
      );
      
      _sherpaTts = sherpa.OfflineTts(config);
    } catch (e) {
      // Ignore if model not found, fallback to System TTS
      _currentType = VoiceType.system;
      await _initSystem();
    }
  }

  Future<String> _copyAssetToLocal(String assetPath) async {
    final byteData = await rootBundle.load(assetPath);
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/${assetPath.split('/').last}');
    await file.writeAsBytes(byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes));
    return file.path;
  }

  Future<void> speak(String text) async {
    if (_currentType == VoiceType.system) {
      await _initSystem();
      await _flutterTts.speak(text);
    } else {
      if (_sherpaTts == null) await _initSherpa(_currentModel);
      if (_sherpaTts != null) {
        final audio = _sherpaTts!.generate(text: text);
        final directory = await getTemporaryDirectory();
        final wavPath = '${directory.path}/output.wav';
        
        WavUtils.saveWav(
          samples: audio.samples,
          sampleRate: audio.sampleRate,
          filename: wavPath,
        );
        
        await _audioPlayer.setFilePath(wavPath);
        await _audioPlayer.play();
      }
    }
  }

  Future<void> stop() async {
    await _flutterTts.stop();
    await _audioPlayer.stop();
  }

  void dispose() {
    stop();
    _audioPlayer.dispose();
    _sherpaTts?.free();
  }
}
