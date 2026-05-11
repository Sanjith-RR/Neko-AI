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
        child: _AlarmOverlayContent(plugin: this),
      ),
    );
  }

  @override
  Future<dynamic> handleIntent(String action, Map<String, dynamic> data) async {
    if (action.toUpperCase() == "SET" || action.toUpperCase() == "SET_ALARM") {
      final timeStr = data['time'] as String?;
      int? hour;
      int? minute;
      if (timeStr != null) {
        final parts = timeStr.split(':');
        if (parts.length == 2) {
          hour = int.tryParse(parts[0]);
          minute = int.tryParse(parts[1]);
        }
      } else {
        hour = data['hour'] as int?;
        minute = data['minute'] as int?;
      }

      if (hour != null && minute != null) {
        return await _platform.invokeMethod('setAlarm', {
          "hour": hour,
          "minute": minute,
          "message": data['label'] ?? "Neko Alarm"
        });
      }
    }
    return null;
  }
}

class _AlarmOverlayContent extends StatefulWidget {
  final AlarmPlugin plugin;
  const _AlarmOverlayContent({required this.plugin});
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
              final hour = _selectedTime.hour.toString().padLeft(2, '0');
              final minute = _selectedTime.minute.toString().padLeft(2, '0');
              widget.plugin.handleIntent("SET_ALARM", {
                "time": "$hour:$minute",
                "label": "Neko Alarm"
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
