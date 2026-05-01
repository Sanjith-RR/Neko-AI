import 'package:flutter/material.dart';
import 'package:device_calendar/device_calendar.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:android_intent_plus/android_intent.dart';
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
    switch (action.toUpperCase()) {
      case 'SET_CALENDAR':
      case 'ADD':
        return await _addEvent(data);
      case 'READ':
      case 'SUMMARY':
      case 'READ_CALENDAR':
        await readEvents();
        return true;
      case 'OPEN_NATIVE':
        await openNativeCalendar();
        return true;
    }
    return null;
  }

  Future<void> openNativeCalendar() async {
    final intent = AndroidIntent(
      action: 'android.intent.action.VIEW',
      data: 'content://com.android.calendar/time/',
    );
    await intent.launch();
  }

  Future<bool> _addEvent(Map<String, dynamic> data) async {
    await _ensureTimezone();
    final calendars = await _calendarPlugin.retrieveCalendars();
    if (calendars.isSuccess && calendars.data!.isNotEmpty) {
      final primary = calendars.data!.firstWhere((c) => c.isDefault == true, orElse: () => calendars.data!.first);
      
      final title = data['title'] ?? "Neko Event";
      final dateStr = data['date'];
      
      DateTime start = DateTime.now().add(const Duration(days: 1));
      if (dateStr != null) {
        try {
          if (dateStr.toLowerCase() == 'tomorrow') {
            start = DateTime.now().add(const Duration(days: 1));
          } else {
            start = DateTime.parse(dateStr);
          }
        } catch (e) {
          debugPrint("CalendarPlugin: Date parse error: $e");
        }
      }
      
      final eventStart = tz.TZDateTime.from(DateTime(start.year, start.month, start.day, 9, 0), tz.local);
      final eventEnd = eventStart.add(const Duration(hours: 1));

      final event = Event(primary.id, title: title, start: eventStart, end: eventEnd);
      final result = await _calendarPlugin.createOrUpdateEvent(event);
      return result?.isSuccess ?? false;
    }
    return false;
  }

  Future<void> readEvents() async {
    final events = await getQuickEvents(days: 1);
    if (events.isEmpty) {
      _voice.speak("Your schedule is clear for today, boss.");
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
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(Duration(days: days));
    
    final calendars = await _calendarPlugin.retrieveCalendars();
    if (calendars.isSuccess && calendars.data != null && calendars.data!.isNotEmpty) {
      final primary = calendars.data!.firstWhere((c) => c.isDefault == true, orElse: () => calendars.data!.first);
      final events = await _calendarPlugin.retrieveEvents(primary.id, RetrieveEventsParams(startDate: startOfDay, endDate: endOfDay));
      if (events.isSuccess) {
        return events.data ?? [];
      }
    }
    return [];
  }

  Future<Map<DateTime, List<Event>>> getRangeEvents(DateTime start, DateTime end) async {
    await _ensureTimezone();
    final calendars = await _calendarPlugin.retrieveCalendars();
    if (calendars.isSuccess && calendars.data != null && calendars.data!.isNotEmpty) {
      final primary = calendars.data!.firstWhere((c) => c.isDefault == true, orElse: () => calendars.data!.first);
      final events = await _calendarPlugin.retrieveEvents(primary.id, RetrieveEventsParams(startDate: start, endDate: end));
      
      if (events.isSuccess && events.data != null) {
        final Map<DateTime, List<Event>> eventMap = {};
        for (var event in events.data!) {
          if (event.start == null) continue;
          final date = DateTime(event.start!.year, event.start!.month, event.start!.day);
          eventMap[date] = (eventMap[date] ?? [])..add(event);
        }
        return eventMap;
      }
    }
    return {};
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
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Event>> _events = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    final start = DateTime(_focusedDay.year, _focusedDay.month - 1, 1);
    final end = DateTime(_focusedDay.year, _focusedDay.month + 1, 31);
    
    final events = await widget.plugin.getRangeEvents(start, end);
    if (mounted) {
      setState(() {
        _events = events;
        _isLoading = false;
      });
    }
  }

  List<Event> _getEventsForDay(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    return _events[date] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TableCalendar(
          firstDay: DateTime.now().subtract(const Duration(days: 365)),
          lastDay: DateTime.now().add(const Duration(days: 365)),
          focusedDay: _focusedDay,
          calendarFormat: _calendarFormat,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          onDaySelected: (selectedDay, focusedDay) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
          },
          onFormatChanged: (format) {
            setState(() => _calendarFormat = format);
          },
          onPageChanged: (focusedDay) {
            _focusedDay = focusedDay;
            _loadEvents();
          },
          eventLoader: _getEventsForDay,
          calendarStyle: CalendarStyle(
            todayDecoration: BoxDecoration(color: Colors.deepPurpleAccent.withOpacity(0.5), shape: BoxShape.circle),
            selectedDecoration: const BoxDecoration(color: Colors.deepPurpleAccent, shape: BoxShape.circle),
            markerDecoration: const BoxDecoration(color: Colors.pinkAccent, shape: BoxShape.circle),
          ),
          headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
        ),
        const Divider(),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(20.0),
            child: CircularProgressIndicator(color: Colors.deepPurpleAccent),
          )
        else
          SizedBox(
            height: 250, // Fixed height to avoid unbounded height constraints
            child: _buildEventList(),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => widget.plugin.handleIntent('READ_CALENDAR', {}),
                  icon: const Icon(Icons.volume_up),
                  label: const Text("Read Summary"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurpleAccent.withOpacity(0.1),
                    foregroundColor: Colors.deepPurpleAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => widget.plugin.openNativeCalendar(),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text("Open App"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurpleAccent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEventList() {
    final dailyEvents = _getEventsForDay(_selectedDay!);
    if (dailyEvents.isEmpty) {
      return const Center(child: Text("No events for this day."));
    }

    return ListView.builder(
      itemCount: dailyEvents.length,
      itemBuilder: (context, i) {
        final e = dailyEvents[i];
        return ListTile(
          leading: const Icon(Icons.event, color: Colors.deepPurpleAccent),
          title: Text(e.title ?? "Untitled", style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(e.start != null ? DateFormat('HH:mm').format(e.start!) : "All day"),
        );
      },
    );
  }
}
