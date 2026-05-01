import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'plugin_base.dart';
import 'control_overlay.dart';

class AlarmPlugin extends NekoPlugin {
  @override
  String get id => "alarm";
  @override
  String get title => "Alarm";
  @override
  IconData get icon => Icons.alarm;
  @override
  Color get color => Colors.orange;

  static const _platform = MethodChannel('com.example.neko/assistant');

  @override
  void triggerUI(BuildContext context, {Map<String, dynamic>? initialData}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => NekoControlOverlay(
        title: "Set Alarm",
        accentColor: color,
        child: _AlarmOverlayContent(),
      ),
    );
  }

  @override
  Future<dynamic> handleIntent(String action, Map<String, dynamic> data) async {
    if (action == "SET") {
      return await _platform.invokeMethod('setAlarm', data);
    }
    return null;
  }
}

class _AlarmOverlayContent extends StatefulWidget {
  @override
  State<_AlarmOverlayContent> createState() => _AlarmOverlayContentState();
}

class _AlarmOverlayContentState extends State<_AlarmOverlayContent> {
  TimeOfDay _selectedTime = TimeOfDay.now();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: () async {
            final picked = await showTimePicker(context: context, initialTime: _selectedTime);
            if (picked != null) setState(() => _selectedTime = picked);
          },
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              _selectedTime.format(context),
              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.orange),
            ),
          ),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          height: 60,
          child: ElevatedButton(
            onPressed: () {
              AlarmPlugin().handleIntent("SET", {
                "hour": _selectedTime.hour,
                "minute": _selectedTime.minute,
                "message": "Neko Alarm"
              });
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text("Set Native Alarm", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}
