import 'package:flutter/material.dart';
import 'plugin_base.dart';

class PluginManager {
  static final PluginManager _instance = PluginManager._internal();
  factory PluginManager() => _instance;
  PluginManager._internal();

  final Map<String, NekoPlugin> _plugins = {};

  void registerPlugin(NekoPlugin plugin) {
    _plugins[plugin.id] = plugin;
  }

  List<NekoPlugin> get allPlugins => _plugins.values.toList();

  Future<dynamic> dispatch(SystemIntent intent) async {
    final plugin = _plugins[intent.pluginId];
    if (plugin != null) {
      return await plugin.handleIntent(intent.action, intent.data);
    }
    throw Exception("Plugin ${intent.pluginId} not found");
  }

  void openUI(String pluginId, BuildContext context, {Map<String, dynamic>? initialData}) {
    final plugin = _plugins[pluginId];
    if (plugin != null) {
      plugin.triggerUI(context, initialData: initialData);
    }
  }
}
