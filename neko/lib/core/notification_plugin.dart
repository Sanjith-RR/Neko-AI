import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../notification_service.dart';
import '../voice_service.dart';
import 'plugin_base.dart';
import 'control_overlay.dart';

class NotificationPlugin extends NekoPlugin {
  @override
  String get id => "notifications";
  @override
  String get title => "Notification Hub";
  @override
  IconData get icon => Icons.notifications_active;
  @override
  Color get color => Colors.blueAccent;

  final NekoNotificationListener _listener = NekoNotificationListener();
  final NekoVoiceService _voice = NekoVoiceService();
  static const _platform = MethodChannel('com.example.neko/assistant');

  // Monitoring State
  bool isReadingAloud = false;
  int remainingToRead = 0; // For "Read next N"
  List<String> keywords = [];
  bool isServiceEnabled = false;
  
  void initMonitoring() async {
    isServiceEnabled = await _platform.invokeMethod('isNotificationServiceEnabled');
    _listener.notificationStream.listen((notification) {
      final text = "${notification.title ?? "New message"} says ${notification.text ?? ""}";
      
      // 1. Check Keywords
      bool matchKeyword = false;
      if (keywords.isNotEmpty) {
        for (var k in keywords) {
          if (text.toLowerCase().contains(k.toLowerCase())) {
            matchKeyword = true;
            break;
          }
        }
      }

      // 2. Logic for Reading Aloud
      if (isReadingAloud || (remainingToRead > 0) || (keywords.isNotEmpty && matchKeyword)) {
        _voice.speak(text);
        if (remainingToRead > 0) remainingToRead--;
      }
    });
  }

  @override
  void triggerUI(BuildContext context, {Map<String, dynamic>? initialData}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => NekoControlOverlay(
        title: "Notification Monitor",
        accentColor: color,
        child: _NotificationOverlayContent(plugin: this),
      ),
    );
  }

  @override
  Future<dynamic> handleIntent(String action, Map<String, dynamic> data) async {
    if (action.toUpperCase() == "NOTIFY" || action.toUpperCase() == "LISTEN_NOTIFICATIONS") {
      final mode = data['mode']?.toString().toLowerCase();
      final n = data['n'] ?? data['count'];

      if (mode == "continuous") {
        isReadingAloud = true;
        remainingToRead = 0;
        _voice.speak("Continuous notification monitoring enabled, boss.");
      } else if (mode == "stop" || data['enable'] == false) {
        isReadingAloud = false;
        remainingToRead = 0;
        _voice.speak("Notification monitoring disabled.");
      } else if (mode == "count" && n != null) {
        isReadingAloud = false;
        remainingToRead = int.tryParse(n.toString()) ?? 0;
        _voice.speak("Monitoring the next $remainingToRead notifications, boss.");
      } else if (data.containsKey('enable')) {
        isReadingAloud = data['enable'] == true;
        remainingToRead = 0;
        _voice.speak("Notification monitoring ${isReadingAloud ? 'enabled' : 'disabled'}, boss.");
      }
      return true;
    }
    return null;
  }
}

class _NotificationOverlayContent extends StatefulWidget {
  final NotificationPlugin plugin;
  const _NotificationOverlayContent({required this.plugin});

  @override
  State<_NotificationOverlayContent> createState() => _NotificationOverlayContentState();
}

class _NotificationOverlayContentState extends State<_NotificationOverlayContent> {
  final _keywordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!widget.plugin.isServiceEnabled)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.2),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.amber),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning, color: Colors.amber),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text("Notification access is required for this feature to work.", style: TextStyle(fontSize: 13)),
                ),
                TextButton(
                  onPressed: () async {
                    await NotificationPlugin._platform.invokeMethod('openNotificationSettings');
                    // Re-check after returning
                    final enabled = await NotificationPlugin._platform.invokeMethod('isNotificationServiceEnabled');
                    setState(() => widget.plugin.isServiceEnabled = enabled);
                  },
                  child: const Text("SETUP"),
                ),
              ],
            ),
          ),
        SwitchListTile(
          title: const Text("Continuous Read Aloud", style: TextStyle(fontWeight: FontWeight.bold)),
          subtitle: const Text("Neko will read every incoming notification."),
          value: widget.plugin.isReadingAloud,
          activeColor: Colors.blueAccent,
          onChanged: (val) async {
            await widget.plugin.handleIntent('NOTIFY', {'mode': val ? 'continuous' : 'stop'});
            setState(() {});
          },
        ),
        const Divider(),
        ListTile(
          title: const Text("Read Next N Notifications"),
          subtitle: Text(widget.plugin.remainingToRead > 0 
            ? "Remaining: ${widget.plugin.remainingToRead}" 
            : "Set a limit to auto-stop"),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove), 
                onPressed: () async {
                  await widget.plugin.handleIntent('NOTIFY', {
                    'mode': 'count', 
                    'n': widget.plugin.remainingToRead - 1
                  });
                  setState(() {});
                }
              ),
              IconButton(
                icon: const Icon(Icons.add), 
                onPressed: () async {
                  await widget.plugin.handleIntent('NOTIFY', {
                    'mode': 'count', 
                    'n': widget.plugin.remainingToRead + 1
                  });
                  setState(() {});
                }
              ),
            ],
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: TextField(
            controller: _keywordController,
            decoration: InputDecoration(
              hintText: "Add keyword (e.g. 'Emergency')",
              suffixIcon: IconButton(
                icon: const Icon(Icons.add_circle),
                onPressed: () {
                  if (_keywordController.text.isNotEmpty) {
                    setState(() {
                      widget.plugin.keywords.add(_keywordController.text);
                      _keywordController.clear();
                    });
                  }
                },
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          children: widget.plugin.keywords.map((k) => Chip(
            label: Text(k),
            onDeleted: () => setState(() => widget.plugin.keywords.remove(k)),
          )).toList(),
        ),
      ],
    );
  }
}
