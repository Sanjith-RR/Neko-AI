import 'package:flutter/material.dart';
import 'core/plugin_manager.dart';
import 'core/plugin_base.dart';
import 'cloud_llm_service.dart';
import 'connectivity_service.dart';

class NekoOrchestrator {
  final CloudLlmService _llm;
  final PluginManager _pluginManager = PluginManager();
  final ConnectivityService _connectivity = ConnectivityService();
  final Map<String, dynamic> _executionState = {};

  NekoOrchestrator({required CloudLlmService llm}) : _llm = llm;

  void clearConversation() {
    _llm.clearHistory();
    _executionState.clear();
  }
  
  int get conversationLength => _llm.messageCount;

  Future<LlmResponse> processInput(String input, BuildContext context, {bool isRetry = false}) async {
    if (_llm.messageCount >= 40) {
      return LlmResponse(text: "Boss, our context is bloated. Clear the chat so I can think clearly.");
    }

    if (!await _connectivity.hasInternet()) {
      if (!isRetry) {
        await _connectivity.attemptRestoreConnectivity();
        return LlmResponse(text: "No internet. Attempting reconnection...");
      } else {
        return LlmResponse(text: "Still offline. I'm anchored to this device without a signal.");
      }
    }

    try {
      final llmRes = await _llm.getFullResponse(input);

      if (llmRes.actions.isNotEmpty) {
        _executeActionQueue(llmRes.actions, context);
      }

      return llmRes;
    } catch (e) {
      return LlmResponse(text: "System error: $e");
    }
  }

  Future<void> _executeActionQueue(List<LlmAction> actions, BuildContext context) async {
    for (final action in actions) {
      if (_shouldSkipAction(action)) continue;
      final result = await _executeSingleAction(action, context);
      if (action.resultKey != null) _executionState[action.resultKey!] = result;
    }
  }

  bool _shouldSkipAction(LlmAction action) {
    if (action.condition == null) return false;
    final conditionIf = action.condition!['if'] as String?;
    if (conditionIf == null) return false;
    try {
      final parts = conditionIf.split(' ');
      if (parts.length == 3) {
        final key = parts[0];
        final op = parts[1];
        final valStr = parts[2];
        final stateVal = _executionState[key];
        dynamic targetVal;
        if (valStr == 'true') targetVal = true;
        else if (valStr == 'false') targetVal = false;
        else targetVal = valStr;
        if (op == '==') return stateVal != targetVal;
        if (op == '!=') return stateVal == targetVal;
      }
    } catch (e) { debugPrint("Condition error: $e"); }
    return false;
  }

  Future<dynamic> _executeSingleAction(LlmAction action, BuildContext context) async {
    final tool = action.tool.toLowerCase();
    final p = action.params;
    debugPrint("NEKO EXEC -> $tool with $p");

    // Unified flexible routing
    if (tool.contains('flashlight')) {
      final state = p['action']?.toString().toLowerCase() ?? (tool.contains('on') ? 'on' : 'off');
      return _pluginManager.dispatch(SystemIntent(pluginId: 'flashlight', action: state, data: {}));
    }
    
    if (tool.contains('wait') || tool == 'delay') {
      final sec = p['seconds'] ?? p['duration'] ?? p['time'] ?? 1.0;
      await Future.delayed(Duration(milliseconds: (sec.toDouble() * 1000).toInt()));
      return true;
    }

    if (tool.contains('alarm')) {
      final label = p['label'] ?? p['task'] ?? p['title'] ?? "Reminder";
      return _pluginManager.dispatch(SystemIntent(pluginId: 'alarm', action: 'SET_ALARM', data: {
        'time': p['time'],
        'label': "Neko Alarm: $label",
      }));
    }

    if (tool.contains('calendar')) {
      if (tool.contains('read')) {
        return _pluginManager.dispatch(SystemIntent(pluginId: 'calendar', action: 'READ', data: {}));
      }
      if (tool == 'open_native_calendar' || tool.contains('open_native')) {
        return _pluginManager.dispatch(SystemIntent(pluginId: 'calendar', action: 'OPEN_NATIVE', data: {}));
      }
      if (tool.contains('set') || tool.contains('add') || tool == 'set_calendar') {
        return _pluginManager.dispatch(SystemIntent(pluginId: 'calendar', action: 'ADD', data: p));
      }
      return _pluginManager.openUI('calendar', context, initialData: p);
    }

    if (tool.contains('task')) {
      if (tool.contains('read') || tool.contains('summary')) {
        return _pluginManager.dispatch(SystemIntent(pluginId: 'tasks', action: 'READ', data: {}));
      }
      
      // HIL: Confirmation for deletion
      if (tool.contains('delete')) {
        final confirmed = await _showConfirmationDialog(context, "Delete Task", "Are you sure you want Neko to delete this task?");
        if (!confirmed) return null;
        return _pluginManager.dispatch(SystemIntent(pluginId: 'tasks', action: 'DELETE_TASK', data: p));
      }

      if (tool.contains('add') || p['action'] == 'add' || p['task'] != null) {
        return _pluginManager.dispatch(SystemIntent(pluginId: 'tasks', action: 'CREATE_TASK', data: {
          'title': p['task'] ?? p['title'] ?? p['query']
        }));
      }
      return _pluginManager.openUI('tasks', context, initialData: p);
    }

    if (tool.contains('notification')) {
      return _pluginManager.dispatch(SystemIntent(pluginId: 'notifications', action: 'NOTIFY', data: p));
    }

    if (tool.contains('youtube')) {
      return _pluginManager.dispatch(SystemIntent(pluginId: 'web', action: 'OPEN_YOUTUBE', data: {
        'query': p['query'] ?? p['search_query']
      }));
    }

    if (tool.contains('web') || tool.contains('browser') || tool == 'google' || tool == 'search' || tool == 'wiki') {
      final query = p['query'] ?? p['search_query'] ?? p['url'];
      if (tool.contains('browse') || tool.contains('open') || tool == 'google') {
        return _pluginManager.dispatch(SystemIntent(pluginId: 'web', action: 'OPEN_URL', data: {
          'url': query.startsWith('http') ? query : "https://www.google.com/search?q=$query"
        }));
      }
      // For research/wiki, we might need a dedicated tool or just browse for now
      return _pluginManager.dispatch(SystemIntent(pluginId: 'web', action: 'OPEN_URL', data: {
        'url': "https://www.google.com/search?q=$query"
      }));
    }

    debugPrint("CRITICAL: Unhandled tool sequence -> $tool");
    return null;
  }

  Future<bool> _showConfirmationDialog(BuildContext context, String title, String content) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text("Confirm", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    ) ?? false;
  }
}
