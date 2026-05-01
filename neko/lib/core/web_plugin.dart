import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'plugin_base.dart';
import 'control_overlay.dart';

class WebPlugin extends NekoPlugin {
  @override
  String get id => "web";
  @override
  String get title => "Web & Media";
  @override
  IconData get icon => Icons.public;
  @override
  Color get color => Colors.blue;

  static const _platform = MethodChannel('com.example.neko/assistant');

  @override
  void triggerUI(BuildContext context, {Map<String, dynamic>? initialData}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => NekoControlOverlay(
        title: "Web & Media Hub",
        accentColor: color,
        child: _WebOverlayContent(plugin: this),
      ),
    );
  }

  @override
  Future<dynamic> handleIntent(String action, Map<String, dynamic> data) async {
    switch (action) {
      case "OPEN_URL":
        final url = data["url"] as String;
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        }
        break;
      case "OPEN_YOUTUBE":
        final query = data["query"] ?? "";
        final url = query.isEmpty 
            ? "https://www.youtube.com" 
            : "https://www.youtube.com/results?search_query=$query";
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        break;
      case "OPEN_BRAVE":
        final query = data["query"];
        await _platform.invokeMethod('openBrave', {"query": query});
        break;
    }
    return null;
  }
}

class _WebOverlayContent extends StatefulWidget {
  final WebPlugin plugin;
  const _WebOverlayContent({required this.plugin});

  @override
  State<_WebOverlayContent> createState() => _WebOverlayContentState();
}

class _WebOverlayContentState extends State<_WebOverlayContent> {
  final _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildQuickAction(
              icon: Icons.video_library,
              label: "YouTube",
              color: Colors.red,
              onTap: () => widget.plugin.handleIntent("OPEN_YOUTUBE", {"query": _searchController.text}),
            ),
            _buildQuickAction(
              icon: Icons.explore,
              label: "Brave",
              color: Colors.orange,
              onTap: () => widget.plugin.handleIntent("OPEN_BRAVE", {"query": _searchController.text}),
            ),
          ],
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: "Enter URL or search...",
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: () {
                final text = _searchController.text;
                if (text.isNotEmpty) {
                  final url = text.startsWith("http") ? text : "https://www.google.com/search?q=$text";
                  widget.plugin.handleIntent("OPEN_URL", {"url": url});
                }
              },
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
          ),
          onSubmitted: (text) {
             if (text.isNotEmpty) {
                final url = text.startsWith("http") ? text : "https://www.google.com/search?q=$text";
                widget.plugin.handleIntent("OPEN_URL", {"url": url});
              }
          },
        ),
      ],
    );
  }

  Widget _buildQuickAction({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
