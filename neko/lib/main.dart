import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:shake/shake.dart';
import 'core/mini_calendar.dart';
import 'core/plugin_manager.dart';
import 'core/alarm_plugin.dart';
import 'core/calendar_plugin.dart';
import 'core/flashlight_plugin.dart';
import 'core/notification_plugin.dart';
import 'core/task_plugin.dart';
import 'core/web_plugin.dart';
import 'core/secure_storage_service.dart';
import 'orchestrator.dart';
import 'cloud_llm_service.dart';
import 'voice_discovery.dart';
import 'voice_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final systemPrompt = await rootBundle.loadString('assets/system_prompt.txt');
  final llmService = CloudLlmService(systemPrompt: systemPrompt);
  final orchestrator = NekoOrchestrator(llm: llmService);

  final manager = PluginManager();
  manager.registerPlugin(AlarmPlugin());
  manager.registerPlugin(CalendarPlugin());
  manager.registerPlugin(FlashlightPlugin());
  manager.registerPlugin(WebPlugin());

  final notificationPlugin = NotificationPlugin();
  notificationPlugin.initMonitoring();
  manager.registerPlugin(notificationPlugin);
  manager.registerPlugin(TaskPlugin());

  runApp(NekoApp(orchestrator: orchestrator));
}

class NekoApp extends StatelessWidget {
  final NekoOrchestrator orchestrator;
  const NekoApp({super.key, required this.orchestrator});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neko AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pinkAccent),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.pinkAccent, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: NekoHomeScreen(orchestrator: orchestrator),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final String? rawJson;
  bool showJson;
  ChatMessage(this.text, this.isUser, {this.rawJson, this.showJson = false});
}

class NekoHomeScreen extends StatefulWidget {
  final NekoOrchestrator orchestrator;
  const NekoHomeScreen({super.key, required this.orchestrator});

  @override
  State<NekoHomeScreen> createState() => _NekoHomeScreenState();
}

class _NekoHomeScreenState extends State<NekoHomeScreen> {
  static const platform = MethodChannel('com.example.neko/assistant');
  final NekoVoiceService _voiceService = NekoVoiceService();
  final TextEditingController _textController = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  late ShakeDetector _shakeDetector;

  @override
  void initState() {
    super.initState();
    _initAssistant();
    _initShake();
    _textController.addListener(() {
      if (mounted) setState(() => _isTyping = _textController.text.isNotEmpty);
    });
    
    _checkKeys();
    
    const greeting = "Wassup boss?";
    _messages.add(ChatMessage(greeting, false));
    _voiceService.speak(greeting);
  }

  void _initShake() {
    _shakeDetector = ShakeDetector.autoStart(
      onPhoneShake: (event) {
        if (mounted) _showNekoVoiceOverlay();
      },
      shakeThresholdGravity: 2.7,
    );
  }

  Future<void> _checkKeys() async {
    final hasKeys = await SecureStorageService().hasKeys();
    if (!hasKeys && mounted) {
      Future.delayed(const Duration(seconds: 1), () => _showSettingsDialog());
    }
  }

  @override
  void dispose() {
    _shakeDetector.stopListening();
    super.dispose();
  }

  Future<void> _initAssistant() async {
    platform.setMethodCallHandler((call) async {
      if (call.method == "onAssistantInvoked") {
        _showNekoVoiceOverlay();
      }
    });
  }

  void _handleSubmitted(String text) async {
    if (text.isEmpty) return;
    _textController.clear();
    setState(() {
      _messages.add(ChatMessage(text, true));
    });

    final response = await widget.orchestrator.processInput(text, context);

    setState(() {
      _messages.add(ChatMessage(
        response.text,
        false,
        rawJson: response.rawJson,
      ));
    });
    await _voiceService.speak(response.text);
  }

  void _clearChat() {
    widget.orchestrator.clearConversation();
    setState(() {
      _messages.clear();
      const greeting = "Conversation reset. Context cleared. What now, boss?";
      _messages.add(ChatMessage(greeting, false));
    });
  }

  void _showNekoVoiceOverlay() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          NekoAssistantOverlay(onResult: (text) => _handleSubmitted(text)),
    );
  }

  void _showSettingsDialog() {
    final groqController = TextEditingController();
    final geminiController = TextEditingController();
    final storage = SecureStorageService();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Neko API Settings"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Provide at least one key to wake Neko's brain.", style: TextStyle(fontSize: 12)),
            const SizedBox(height: 16),
            TextField(
              controller: groqController,
              decoration: const InputDecoration(labelText: "Groq API Key", border: OutlineInputBorder()),
              obscureText: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: geminiController,
              decoration: const InputDecoration(labelText: "Gemini API Key", border: OutlineInputBorder()),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              if (groqController.text.isNotEmpty) await storage.setGroqKey(groqController.text);
              if (geminiController.text.isNotEmpty) await storage.setGeminiKey(geminiController.text);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Keys secured. Neko is ready.")));
            },
            child: const Text("SAVE KEYS"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Neko Companion',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: _clearChat,
            tooltip: 'Clear Chat Context',
          ),
          IconButton(
            icon: const Icon(Icons.flashlight_on),
            onPressed: () => PluginManager().openUI("flashlight", context),
          ),
        ],
      ),
      drawer: _buildFrostedDrawer(context),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.surface,
              Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const NekoMiniCalendar(),
              Expanded(
                child: ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    return _buildChatBubble(msg);
                  },
                ),
              ),
              _buildInputArea(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatBubble(ChatMessage msg) {
    final isUser = msg.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75),
                decoration: BoxDecoration(
                  color: isUser
                      ? Colors.pinkAccent.withOpacity(0.9)
                      : Theme.of(context).cardColor.withOpacity(0.8),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(20),
                    topRight: const Radius.circular(20),
                    bottomLeft: Radius.circular(isUser ? 20 : 0),
                    bottomRight: Radius.circular(isUser ? 0 : 20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (msg.text.isNotEmpty)
                      Text(
                        msg.text,
                        style: TextStyle(
                          color: isUser
                              ? Colors.white
                              : Theme.of(context).textTheme.bodyLarge?.color,
                          fontSize: 15,
                        ),
                      ),
                    if (msg.rawJson != null) ...[
                      if (msg.text.isNotEmpty) const Divider(height: 20),
                      if (msg.showJson)
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            msg.rawJson!,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 10,
                              color: Colors.grey,
                            ),
                          ),
                        )
                      else if (msg.text.isEmpty)
                        const Text(
                          "[Action Only Response]",
                          style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey, fontSize: 12),
                        ),
                    ],
                  ],
                ),
              ),
              if (!isUser && msg.rawJson != null)
                Positioned(
                  right: 4,
                  top: 8,
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () =>
                            setState(() => msg.showJson = !msg.showJson),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: Colors.blueAccent.withOpacity(0.3)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 1,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            msg.showJson
                                ? Icons.keyboard_arrow_up
                                : Icons.keyboard_arrow_down,
                            size: 16,
                            color: Colors.blueAccent,
                          ),
                        ),
                      ),
                      if (msg.text.isNotEmpty)
                        GestureDetector(
                          onTap: () => _voiceService.stop(),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.pinkAccent.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.stop,
                                size: 14, color: Colors.pinkAccent),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor.withOpacity(0.5),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Theme.of(context).canvasColor.withOpacity(0.8),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.pinkAccent.withOpacity(0.3)),
              ),
              child: TextField(
                controller: _textController,
                decoration: const InputDecoration(
                  hintText: "Ask Neko something...",
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _isTyping
                ? () => _handleSubmitted(_textController.text)
                : _showNekoVoiceOverlay,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.pinkAccent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.pinkAccent.withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                _isTyping ? Icons.send : Icons.mic,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFrostedDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: Theme.of(context).cardColor.withOpacity(0.8),
          child: Column(
            children: [
              const DrawerHeader(
                decoration: BoxDecoration(color: Colors.pinkAccent),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                          radius: 35,
                          backgroundColor: Colors.white,
                          backgroundImage: const AssetImage('assets/images/one.png')),
                      SizedBox(height: 10),
                      Text('System Hub',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: PluginManager().allPlugins.map((plugin) {
                    return ListTile(
                      leading: Icon(plugin.icon, color: plugin.color),
                      title: Text(plugin.title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w500)),
                      onTap: () {
                        Navigator.pop(context);
                        plugin.triggerUI(context);
                      },
                    );
                  }).toList(),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.settings, color: Colors.grey),
                title: const Text('API Settings'),
                onTap: () {
                  Navigator.pop(context);
                  _showSettingsDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.record_voice_over),
                title: const Text('Voice Discovery'),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const VoiceDiscoveryPage())),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class NekoAssistantOverlay extends StatefulWidget {
  final Function(String) onResult;
  const NekoAssistantOverlay({super.key, required this.onResult});

  @override
  State<NekoAssistantOverlay> createState() => _NekoAssistantOverlayState();
}

class _NekoAssistantOverlayState extends State<NekoAssistantOverlay> {
  final SpeechToText _speechToText = SpeechToText();
  String _status = "Listening...";

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  void _initSpeech() async {
    if (await _speechToText.initialize()) {
      _speechToText.listen(onResult: (result) {
        setState(() => _status = result.recognizedWords);
        if (result.finalResult) {
          widget.onResult(result.recognizedWords);
          Navigator.pop(context);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
              radius: 30,
              backgroundColor: Colors.pinkAccent,
              backgroundImage: const AssetImage('assets/images/one.png')),
          const SizedBox(height: 20),
          Text(_status,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          const LinearProgressIndicator(color: Colors.pinkAccent),
        ],
      ),
    );
  }
}
