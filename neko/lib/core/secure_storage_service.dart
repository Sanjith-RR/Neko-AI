import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage();
  
  static const String _groqKey = 'GROQ_API_KEY';
  static const String _geminiKey = 'GEMINI_API_KEY';

  Future<void> setGroqKey(String key) async => await _storage.write(key: _groqKey, value: key);
  Future<String?> getGroqKey() async => await _storage.read(key: _groqKey);

  Future<void> setGeminiKey(String key) async => await _storage.write(key: _geminiKey, value: key);
  Future<String?> getGeminiKey() async => await _storage.read(key: _geminiKey);

  Future<bool> hasKeys() async {
    final groq = await getGroqKey();
    final gemini = await getGeminiKey();
    return (groq != null && groq.isNotEmpty) || (gemini != null && gemini.isNotEmpty);
  }
}
