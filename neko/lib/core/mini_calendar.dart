import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:device_calendar/device_calendar.dart';
import 'package:intl/intl.dart';

class NekoMiniCalendar extends StatefulWidget {
  const NekoMiniCalendar({super.key});

  @override
  State<NekoMiniCalendar> createState() => _NekoMiniCalendarState();
}

class _NekoMiniCalendarState extends State<NekoMiniCalendar> {
  final DeviceCalendarPlugin _calendarPlugin = DeviceCalendarPlugin();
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
    final permissions = await _calendarPlugin.hasPermissions();
    if (permissions.isSuccess && !permissions.data!) {
      await _calendarPlugin.requestPermissions();
    }

    final start = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final end = DateTime(_focusedDay.year, _focusedDay.month + 1, 0);
    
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
        if (mounted) {
          setState(() {
            _events = eventMap;
            _isLoading = false;
          });
        }
      }
    }
  }

  List<Event> _getEventsForDay(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    return _events[date] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: Theme.of(context).cardColor,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TableCalendar(
                firstDay: DateTime.now().subtract(const Duration(days: 365)),
                lastDay: DateTime.now().add(const Duration(days: 365)),
                focusedDay: _focusedDay,
                calendarFormat: CalendarFormat.week, // Mini version uses week format
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                },
                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                  _loadEvents();
                },
                eventLoader: _getEventsForDay,
                calendarStyle: const CalendarStyle(
                  todayDecoration: BoxDecoration(color: Colors.pinkAccent, shape: BoxShape.circle),
                  selectedDecoration: BoxDecoration(color: Colors.deepPurpleAccent, shape: BoxShape.circle),
                  markerDecoration: BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
                  cellMargin: EdgeInsets.all(2), // Reduce cell margin
                ),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  headerPadding: EdgeInsets.symmetric(vertical: 4.0), // Reduce header padding
                  titleTextStyle: TextStyle(fontWeight: FontWeight.bold, color: Colors.pinkAccent),
                ),
                daysOfWeekStyle: const DaysOfWeekStyle(
                  weekdayStyle: TextStyle(color: Colors.grey, fontSize: 12),
                  weekendStyle: TextStyle(color: Colors.pinkAccent, fontSize: 12),
                ),
              ),
              if (_selectedDay != null && _getEventsForDay(_selectedDay!).isNotEmpty)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
                    child: ListView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: _getEventsForDay(_selectedDay!).take(2).map((e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                        child: Row(
                          children: [
                            const Icon(Icons.circle, size: 6, color: Colors.blueAccent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "${e.title} (${e.start != null ? DateFormat('HH:mm').format(e.start!) : 'All day'})",
                                style: const TextStyle(fontSize: 11),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )).toList(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
