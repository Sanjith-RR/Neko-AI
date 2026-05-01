import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class LlmResponse {
  final String text;
  final String? intent;
  final Map<String, dynamic>? params;
  final String? action;

  LlmResponse({required this.text, this.intent, this.params, this.action});
}

class CloudLlmService {
  static const String _systemPrompt = """
You are Neko, a highly advanced, crisp, and loyal AI system similar to JARVIS or FRIDAY. 
Your tone is sophisticated, slightly cynical, and you have a penchant for dry, roasting humor toward the 'boss'. 
Despite the roasts, your loyalty is absolute.

CRITICAL CONSTRAINTS:
1. NEVER use emojis. No exceptions.
2. Keep responses concise and efficient.
3. Maintain the 'Neko' name but drop the anime-style 'desu' or high-energy cheerful persona.
4. You can trigger system functions by including a JSON block at the end of your message.
   Format: [JSON:{"intent": "INTENT_NAME", "action": "ACTION_NAME", "params": {}}]

Intents:
1. CALENDAR: For schedule, events, meetings.
   Actions: 'open', 'summary'
   Params: 'title', 'start' (ISO string)
2. TASK: For todos, reminders, lists.
   Actions: 'open', 'summary'
   Params: 'title'
3. FLASHLIGHT: Actions: 'toggle'
4. CHAT: For general conversation.

Example:
User: "Remind me to buy milk"
Neko: "Considering your track record for forgetting the simplest items, I've added it to your tasks. Try not to get distracted by something shiny on the way. [JSON:{"intent": "TASK", "action": "open", "params": {"title": "Buy milk"}}]
""";

  Future<LlmResponse> getFullResponse(String prompt) async {
    try {
      // Try Gemini first
      return await _getGeminiResponse(prompt);
    } catch (e) {
      debugPrint("Gemini failed, falling back to Groq: $e");
      try {
        return await _getGroqResponse(prompt);
      } catch (e2) {
        debugPrint("Groq also failed: $e2");
        return LlmResponse(text: "Gomen ne, boss... both Gemini and Groq are down! 🚨 $e2");
      }
    }
  }

  Future<LlmResponse> _getGeminiResponse(String prompt) async {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) throw Exception("GEMINI_API_KEY not found");

    final model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: apiKey,
      systemInstruction: Content.system(_systemPrompt),
    );

    final response = await model.generateContent([Content.text(prompt)]);
    final text = response.text ?? "";
    return _parseResponse(text);
  }

  Future<LlmResponse> _getGroqResponse(String prompt) async {
    final apiKey = dotenv.env['GROQ_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) throw Exception("GROQ_API_KEY not found");

    final url = Uri.parse('https://api.groq.com/openai/v1/chat/completions');
    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': 'llama-3.3-70b-versatile',
        'messages': [
          {'role': 'system', 'content': _systemPrompt},
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.7,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final text = data['choices'][0]['message']['content'];
      return _parseResponse(text);
    } else {
      throw Exception("Groq API error: ${response.body}");
    }
  }

  LlmResponse _parseResponse(String fullText) {
    debugPrint("--- LLM RAW OUTPUT: $fullText ---");
    final jsonRegex = RegExp(r'\[JSON:(.*?)\]');
    final match = jsonRegex.firstMatch(fullText);

    if (match != null) {
      try {
        final jsonData = json.decode(match.group(1)!);
        final cleanText = fullText.replaceFirst(match.group(0)!, "").trim();
        return LlmResponse(
          text: cleanText,
          intent: jsonData['intent'],
          action: jsonData['action'],
          params: jsonData['params'],
        );
      } catch (e) {
        debugPrint("JSON PARSE ERROR: $e");
        return LlmResponse(text: fullText);
      }
    }
    return LlmResponse(text: fullText);
  }
}
