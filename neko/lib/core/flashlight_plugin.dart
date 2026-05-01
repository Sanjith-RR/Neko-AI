import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'plugin_base.dart';

class FlashlightPlugin extends NekoPlugin {
  @override
  String get id => "flashlight";
  @override
  String get title => "Flashlight";
  @override
  IconData get icon => Icons.flashlight_on;
  @override
  Color get color => Colors.yellow;

  static const _platform = MethodChannel('com.example.neko/assistant');
  bool _isOn = false;

  @override
  void triggerUI(BuildContext context, {Map<String, dynamic>? initialData}) {
    _isOn = !_isOn;
    handleIntent("TOGGLE", {"status": _isOn});
  }

  @override
  Future<dynamic> handleIntent(String action, Map<String, dynamic> data) async {
    bool targetStatus = false;
    
    if (action == "TOGGLE") {
      targetStatus = data["status"] ?? !_isOn;
    } else if (action.toUpperCase() == "ON") {
      targetStatus = true;
    } else if (action.toUpperCase() == "OFF") {
      targetStatus = false;
    } else {
      return null;
    }

    _isOn = targetStatus;
    return await _platform.invokeMethod('toggleFlashlight', {"status": _isOn});
  }
}
