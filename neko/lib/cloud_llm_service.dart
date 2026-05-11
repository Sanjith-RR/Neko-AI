import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'core/secure_storage_service.dart';

class LlmAction {
  final String tool;
  final Map<String, dynamic> params;
  final String? resultKey;
  final Map<String, dynamic>? condition;

  LlmAction({
    required this.tool, 
    this.params = const {}, 
    this.resultKey, 
    this.condition
  });
}

class LlmMessage {
  final String role;
  final String content;
  LlmMessage({required this.role, required this.content});

  Map<String, String> toGroq() {
    String normalizedRole = (role == 'model') ? 'assistant' : role;
    return {'role': normalizedRole, 'content': content};
  }

  Content toGemini() {
    if (role == 'user') return Content.text(content);
    return Content.model([TextPart(content)]);
  }
}

class LlmResponse {
  final String text;
  final List<LlmAction> actions;
  final String? rawJson;

  LlmResponse({required this.text, this.actions = const [], this.rawJson});
}

class CloudLlmService {
  final String systemPrompt;
  final List<LlmMessage> _history = [];
  static const int _maxContext = 20;

  CloudLlmService({required this.systemPrompt});

  void clearHistory() => _history.clear();
  int get messageCount => _history.length;

  Future<LlmResponse> getFullResponse(String prompt) async {
    _history.add(LlmMessage(role: 'user', content: prompt));
    
    if (_history.length > _maxContext) {
      _history.removeAt(0);
    }

    try {
      return await _getGroqResponse();
    } catch (e) {
      debugPrint("Groq failed, falling back: $e");
      try {
        return await _getGeminiResponse();
      } catch (e2) {
        return LlmResponse(text: "Cognitive cores offline. $e2");
      }
    }
  }

  Future<LlmResponse> _getGeminiResponse() async {
    final storage = SecureStorageService();
    final apiKey = await storage.getGeminiKey();
    if (apiKey == null || apiKey.isEmpty) throw Exception("No Gemini API Key found in secure storage.");

    final model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: apiKey,
      systemInstruction: Content.system(systemPrompt),
    );

    final chatHistory = _history.take(_history.length - 1).map((e) => e.toGemini()).toList();
    final chat = model.startChat(history: chatHistory);
    final response = await chat.sendMessage(Content.text(_history.last.content));
    
    final text = response.text ?? "";
    _history.add(LlmMessage(role: 'model', content: text));
    return _parseResponse(text);
  }

  Future<LlmResponse> _getGroqResponse() async {
    final storage = SecureStorageService();
    final apiKey = await storage.getGroqKey();
    if (apiKey == null || apiKey.isEmpty) throw Exception("No Groq API Key found in secure storage.");

    final url = Uri.parse('https://api.groq.com/openai/v1/chat/completions');
    final messages = [
      {'role': 'system', 'content': systemPrompt},
      ..._history.map((e) => e.toGroq()),
    ];

    final response = await http.post(
      url,
      headers: {'Authorization': 'Bearer $apiKey', 'Content-Type': 'application/json'},
      body: jsonEncode({
        'model': 'llama-3.3-70b-versatile',
        'messages': messages,
        'temperature': 0.5,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final text = data['choices'][0]['message']['content'];
      _history.add(LlmMessage(role: 'assistant', content: text));
      return _parseResponse(text);
    } else {
      throw Exception("Groq error: ${response.body}");
    }
  }

  LlmResponse _parseResponse(String fullText) {
    debugPrint("--- LLM RAW OUTPUT: $fullText ---");
    
    const separator = r'#$actions=';
    if (!fullText.contains(separator)) {
      return LlmResponse(text: fullText.trim());
    }

    final parts = fullText.split(separator);
    final cleanText = parts[0].trim();
    final actionPart = parts[1].trim();
    
    final List<LlmAction> actions = [];
    try {
      final List<dynamic> jsonData = json.decode(actionPart);
      for (var item in jsonData) {
        actions.add(LlmAction(
          tool: item['tool'],
          params: item['params'] ?? {},
          resultKey: item['result_key'],
          condition: item['condition'],
        ));
      }
    } catch (e) {
      debugPrint("ACTION PARSE ERROR: $e");
    }

    return LlmResponse(
      text: cleanText,
      actions: actions,
      rawJson: actionPart,
    );
  }
}
