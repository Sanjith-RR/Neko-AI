import 'package:flutter/material.dart';
import 'core/plugin_manager.dart';
import 'core/plugin_base.dart';
import 'cloud_llm_service.dart';
import 'connectivity_service.dart';

class NekoOrchestrator {
  final CloudLlmService _llm = CloudLlmService();
  final PluginManager _pluginManager = PluginManager();
  final ConnectivityService _connectivity = ConnectivityService();

  Future<String> processInput(String input, BuildContext context, {bool isRetry = false}) async {
    // Check internet first
    if (!await _connectivity.hasInternet()) {
      if (!isRetry) {
        // First time failing, try to fix it
        await _connectivity.attemptRestoreConnectivity();
        // Give the user a hint and wait a bit
        return "Boss, I don't have internet! 📶 I've tried to turn on WiFi and opened your data settings. Please check them, and then try asking me again, desu!";
      } else {
        return "Still no internet, boss... I can't reach the cloud without a connection! 😿";
      }
    }

    // Get full response from Cloud LLM including structured data
    try {
      final llmRes = await _llm.getFullResponse(input);

      if (llmRes.intent != null) {
        _handleStructuredIntent(llmRes, context);
      }

      return llmRes.text;
    } catch (e) {
      return "Something went wrong with the cloud, boss! 🚨 $e";
    }
  }

  void _handleStructuredIntent(LlmResponse res, BuildContext context) {
    switch (res.intent) {
      case 'TASK':
        if (res.action == 'open') {
          _pluginManager.openUI('tasks', context, initialData: res.params);
        } else if (res.action == 'summary') {
           _pluginManager.dispatch(SystemIntent(pluginId: 'tasks', action: 'read', data: {}));
        }
        break;
      case 'CALENDAR':
        if (res.action == 'open') {
          _pluginManager.openUI('calendar', context, initialData: res.params);
        } else if (res.action == 'summary') {
          _pluginManager.dispatch(SystemIntent(pluginId: 'calendar', action: 'read', data: {}));
        }
        break;
      case 'FLASHLIGHT':
        _pluginManager.dispatch(SystemIntent(pluginId: 'flashlight', action: 'toggle', data: {}));
        break;
    }
  }
}
