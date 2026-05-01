import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'calendar_service.dart';

class NekoServicesScreen extends StatefulWidget {
  const NekoServicesScreen({super.key});

  @override
  State<NekoServicesScreen> createState() => _NekoServicesScreenState();
}

class _NekoServicesScreenState extends State<NekoServicesScreen> {
  static const platform = MethodChannel('com.example.neko/assistant');
  final NekoCalendarService _calendar = NekoCalendarService();
  
  final _eventController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  void _pickTime() async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      platform.invokeMethod('setAlarm', {
        "hour": picked.hour,
        "minute": picked.minute,
        "message": "Neko Alarm"
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Alarm set for ${picked.format(context)}! 🎀")),
      );
    }
  }

  void _addCalendarEvent() async {
    if (_eventController.text.isEmpty) return;
    final result = await _calendar.createEvent(
      title: _eventController.text,
      start: _selectedDate,
      end: _selectedDate.add(const Duration(hours: 1)),
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result ?? "Event added!")));
    _eventController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Neko System Services")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildServiceCard(
            "Alarm Clock",
            "Set a native system alarm",
            Icons.alarm,
            Colors.orange,
            _pickTime,
          ),
          const SizedBox(height: 12),
          _buildCalendarForm(),
          const SizedBox(height: 12),
          _buildServiceCard(
            "Brave Browser",
            "Launch Brave instantly",
            Icons.language,
            Colors.deepOrange,
            () => platform.invokeMethod('openBrave'),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(String title, String sub, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.2), child: Icon(icon, color: color)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(sub),
        onTap: onTap,
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }

  Widget _buildCalendarForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.calendar_month, color: Colors.pinkAccent),
                SizedBox(width: 8),
                Text("Quick Calendar Event", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _eventController,
              decoration: const InputDecoration(hintText: "Event Name", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _addCalendarEvent,
              icon: const Icon(Icons.add),
              label: const Text("Add to Native Calendar"),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pinkAccent, foregroundColor: Colors.white),
            )
          ],
        ),
      ),
    );
  }
}
