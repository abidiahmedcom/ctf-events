import 'package:intl/intl.dart';

class DateTimeUtils {
  // Format date as "Jan 1, 2023"
  static String formatDate(DateTime date) {
    return DateFormat.yMMMd().format(date);
  }
  
  // Format time as "10:30 AM"
  static String formatTime(DateTime time) {
    return DateFormat.jm().format(time);
  }
  
  // Format date and time as "Jan 1, 2023 at 10:30 AM"
  static String formatDateTime(DateTime dateTime) {
    return "${formatDate(dateTime)} at ${formatTime(dateTime)}";
  }
  
  // Format date range as "Jan 1 - Jan 5, 2023"
  static String formatDateRange(DateTime start, DateTime end) {
    if (start.year == end.year && start.month == end.month) {
      // Same month and year
      return "${DateFormat.MMMd().format(start)} - ${DateFormat.MMMd().format(end)}, ${end.year}";
    } else if (start.year == end.year) {
      // Same year, different month
      return "${DateFormat.MMMd().format(start)} - ${DateFormat.MMMd().format(end)}, ${end.year}";
    } else {
      // Different years
      return "${DateFormat.yMMMd().format(start)} - ${DateFormat.yMMMd().format(end)}";
    }
  }
  
  // Get relative time (e.g., "2 days ago", "in 3 hours")
  static String getRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);
    
    if (difference.inDays > 365) {
      return "in ${(difference.inDays / 365).floor()} years";
    } else if (difference.inDays > 30) {
      return "in ${(difference.inDays / 30).floor()} months";
    } else if (difference.inDays > 0) {
      return "in ${difference.inDays} days";
    } else if (difference.inHours > 0) {
      return "in ${difference.inHours} hours";
    } else if (difference.inMinutes > 0) {
      return "in ${difference.inMinutes} minutes";
    } else if (difference.inSeconds > 0) {
      return "in ${difference.inSeconds} seconds";
    } else if (difference.inDays < -365) {
      return "${(difference.inDays.abs() / 365).floor()} years ago";
    } else if (difference.inDays < -30) {
      return "${(difference.inDays.abs() / 30).floor()} months ago";
    } else if (difference.inDays < 0) {
      return "${difference.inDays.abs()} days ago";
    } else if (difference.inHours < 0) {
      return "${difference.inHours.abs()} hours ago";
    } else if (difference.inMinutes < 0) {
      return "${difference.inMinutes.abs()} minutes ago";
    } else {
      return "just now";
    }
  }
  
  // Format duration in hours and minutes
  static String formatDuration(int durationInSeconds) {
    final hours = (durationInSeconds / 3600).floor();
    final minutes = ((durationInSeconds % 3600) / 60).floor();
    
    if (hours > 0 && minutes > 0) {
      return "$hours hours, $minutes minutes";
    } else if (hours > 0) {
      return "$hours hours";
    } else if (minutes > 0) {
      return "$minutes minutes";
    } else {
      return "less than a minute";
    }
  }
  
  // Format duration in days, hours, and minutes
  static String formatDurationExtended(int durationInSeconds) {
    final days = (durationInSeconds / 86400).floor();
    final hours = ((durationInSeconds % 86400) / 3600).floor();
    final minutes = ((durationInSeconds % 3600) / 60).floor();
    
    if (days > 0) {
      if (hours > 0) {
        return "$days days, $hours hours";
      } else {
        return "$days days";
      }
    } else if (hours > 0) {
      if (minutes > 0) {
        return "$hours hours, $minutes minutes";
      } else {
        return "$hours hours";
      }
    } else if (minutes > 0) {
      return "$minutes minutes";
    } else {
      return "less than a minute";
    }
  }
  
  // Get countdown string (e.g., "2d 5h 30m")
  static String getCountdown(DateTime dateTime) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);
    
    if (difference.isNegative) {
      return "Ended";
    }
    
    final days = difference.inDays;
    final hours = difference.inHours % 24;
    final minutes = difference.inMinutes % 60;
    
    if (days > 0) {
      return "${days}d ${hours}h ${minutes}m";
    } else if (hours > 0) {
      return "${hours}h ${minutes}m";
    } else if (minutes > 0) {
      return "${minutes}m";
    } else {
      return "Starting soon";
    }
  }
} 