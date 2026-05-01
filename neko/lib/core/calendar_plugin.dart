import 'package:flutter/material.dart';
import 'package:device_calendar/device_calendar.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'plugin_base.dart';
import 'control_overlay.dart';
import '../voice_service.dart';

class CalendarPlugin extends NekoPlugin {
  @override
  String get id => "calendar";
  @override
  String get title => "Calendar Hub";
  @override
  IconData get icon => Icons.calendar_month;
  @override
  Color get color => Colors.deepPurpleAccent;

  final DeviceCalendarPlugin _calendarPlugin = DeviceCalendarPlugin();
  final NekoVoiceService _voice = NekoVoiceService();
  
  // Cache
  List<Event>? _cachedEvents;
  DateTime? _lastFetch;

  bool _isTimezoneInitialized = false;

  Future<void> _ensureTimezone() async {
    if (_isTimezoneInitialized) return;
    tz_data.initializeTimeZones();
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      _isTimezoneInitialized = true;
    } catch (e) {
      debugPrint("CalendarPlugin: Timezone init error: $e");
    }
  }

  @override
  void triggerUI(BuildContext context, {Map<String, dynamic>? initialData}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => NekoControlOverlay(
        title: "Schedule",
        accentColor: color,
        child: _CalendarOverlayContent(plugin: this, initialData: initialData),
      ),
    );
  }

  @override
  Future<dynamic> handleIntent(String action, Map<String, dynamic> data) async {
    return null;
  }

  Future<void> readEvents() async {
    final events = await getQuickEvents();
    if (events.isEmpty) {
      _voice.speak("Your schedule is clear for today, boss! Desu!");
      return;
    }

    String summary = "You have ${events.length} events today. ";
    for (var e in events) {
      final time = e.start != null ? "at ${e.start!.hour}:${e.start!.minute.toString().padLeft(2, '0')}" : "";
      summary += "${e.title} $time. ";
    }
    _voice.speak(summary);
  }

  Future<List<Event>> getQuickEvents({int days = 1}) async {
    await _ensureTimezone();
    final permissions = await _calendarPlugin.hasPermissions();
    if (permissions.isSuccess && !permissions.data!) {
      await _calendarPlugin.requestPermissions();
    }

    final now = DateTime.now();
    final end = now.add(Duration(days: days));
    
    // Try to find the primary/default calendar first for speed
    final calendars = await _calendarPlugin.retrieveCalendars();
    if (calendars.isSuccess && calendars.data != null && calendars.data!.isNotEmpty) {
      // Find the first default calendar, or the first writable one, or just the first one.
      final primary = calendars.data!.firstWhere(
        (c) => c.isDefault == true, 
        orElse: () => calendars.data!.firstWhere(
          (c) => c.isReadOnly == false, 
          orElse: () => calendars.data!.first
        )
      );
      
      final events = await _calendarPlugin.retrieveEvents(primary.id, RetrieveEventsParams(startDate: now, endDate: end));
      if (events.isSuccess) {
        _cachedEvents = events.data;
        _lastFetch = DateTime.now();
        return events.data ?? [];
      }
    }
    return [];
  }
}

class _CalendarOverlayContent extends StatefulWidget {
  final CalendarPlugin plugin;
  final Map<String, dynamic>? initialData;
  const _CalendarOverlayContent({required this.plugin, this.initialData});

  @override
  State<_CalendarOverlayContent> createState() => _CalendarOverlayContentState();
}

class _CalendarOverlayContentState extends State<_CalendarOverlayContent> {
  List<Event> _events = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    // Use cache if it's fresh (less than 5 mins old)
    if (widget.plugin._cachedEvents != null && 
        widget.plugin._lastFetch != null && 
        DateTime.now().difference(widget.plugin._lastFetch!).inMinutes < 5) {
      setState(() {
        _events = widget.plugin._cachedEvents!;
        _isLoading = false;
      });
      return;
    }

    final events = await widget.plugin.getQuickEvents(days: 7);
    if (mounted) {
      setState(() {
        _events = events;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(40.0),
            child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
          )
        else if (_events.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40.0),
            child: Text("No upcoming events found."),
          )
        else
          SizedBox(
            height: 350,
            child: ListView.builder(
              itemCount: _events.length,
              itemBuilder: (context, i) {
                final e = _events[i];
                return ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.deepPurpleAccent.withOpacity(0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.event, color: Colors.deepPurpleAccent, size: 20),
                  ),
                  title: Text(e.title ?? "Untitled", style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text("${e.start?.day}/${e.start?.month} - ${e.start?.hour}:${e.start?.minute.toString().padLeft(2, '0')}"),
                );
              },
            ),
          ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () => widget.plugin.readEvents(),
          icon: const Icon(Icons.volume_up),
          label: const Text("Summary for Today"),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.deepPurpleAccent, 
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        )
      ],
    );
  }
}
