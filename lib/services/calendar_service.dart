import 'package:add_2_calendar/add_2_calendar.dart';
import '../models/ctf_event.dart';

class CalendarService {
  static final CalendarService _instance = CalendarService._internal();
  factory CalendarService() => _instance;
  CalendarService._internal();

  // Add an event to the device calendar
  Future<bool> addEventToCalendar(CTFEvent event) async {
    try {
      final Event calendarEvent = Event(
        title: event.title,
        description: event.description,
        location: event.isOnsite ? 'On-site' : 'Online',
        startDate: event.startTime,
        endDate: event.endTime,
        allDay: false,
      );
      
      final result = await Add2Calendar.addEvent2Cal(calendarEvent);
      return result;
    } catch (e) {
      // Silently handle calendar errors
      return false;
    }
  }
} 