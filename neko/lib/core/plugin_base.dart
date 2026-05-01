import 'package:flutter/material.dart';

abstract class NekoPlugin {
  String get id;
  String get title;
  IconData get icon;
  Color get color;
  
  /// Trigger the UI for this plugin (usually a Control Center Overlay)
  void triggerUI(BuildContext context, {Map<String, dynamic>? initialData});

  /// Handle a direct system intent (can be called by LLM or UI)
  Future<dynamic> handleIntent(String action, Map<String, dynamic> data);
}

class SystemIntent {
  final String pluginId;
  final String action;
  final Map<String, dynamic> data;

  SystemIntent({required this.pluginId, required this.action, required this.data});
}
