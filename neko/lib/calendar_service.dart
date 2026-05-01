import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';

class NekoCalendarService {
  final DeviceCalendarPlugin _calendarPlugin = DeviceCalendarPlugin();
  bool _isTimezoneInitialized = false;

  NekoCalendarService() {
    _initTimezone();
  }

  Future<void> _initTimezone() async {
    if (_isTimezoneInitialized) return;
    tz_data.initializeTimeZones();
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      _isTimezoneInitialized = true;
    } catch (e) {
      debugPrint("Could not initialize timezone: $e");
    }
  }

  Future<bool> requestPermissions() async {
    var permissionsGranted = await _calendarPlugin.hasPermissions();
    if (permissionsGranted.isSuccess && !permissionsGranted.data!) {
      permissionsGranted = await _calendarPlugin.requestPermissions();
    }
    return permissionsGranted.isSuccess && permissionsGranted.data!;
  }

  Future<String?> createEvent({
    required String title,
    required DateTime start,
    required DateTime end,
    String? description,
    String? location,
  }) async {
    await _initTimezone();
    if (!_isTimezoneInitialized) return "Timezone not initialized";
    if (!await requestPermissions()) return "Permission Denied";

    final calendars = await _calendarPlugin.retrieveCalendars();
    if (calendars.isSuccess && calendars.data != null && calendars.data!.isNotEmpty) {
      // Find the first default calendar, or the first writable one, or just the first one.
      Calendar? primary;
      try {
        primary = calendars.data!.firstWhere(
          (c) => c.isDefault == true, 
          orElse: () => calendars.data!.firstWhere(
            (c) => c.isReadOnly == false, 
            orElse: () => calendars.data!.first
          )
        );
      } catch (e) {
        return "No suitable calendar found";
      }

      final event = Event(
        primary.id,
        title: title,
        start: tz.TZDateTime.from(start, tz.local),
        end: tz.TZDateTime.from(end, tz.local),
        description: description,
        location: location,
      );

      final result = await _calendarPlugin.createOrUpdateEvent(event);
      if (result?.isSuccess == true) {
        return "Event Created: ${result?.data}";
      } else {
        return "Failed to create event: ${result?.errors.map((e) => e.errorMessage).join(', ')}";
      }
    }
    return "No calendars found";
  }
}
