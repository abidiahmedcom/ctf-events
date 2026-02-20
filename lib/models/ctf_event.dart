class CTFEvent {
  final int id;
  final String title;
  final String description;
  final String url;
  final String logoUrl;
  final String format;
  final String ctfTimeUrl;
  final bool isOnsite;
  final bool isVotingEnabled;
  final bool isPublic;
  final DateTime startTime;
  final DateTime endTime;
  final int duration;
  final double weight;
  final List<String> tags;
  final List<Organizer> organizers;
  final List<String> restrictions;
  final bool isBookmarked;

  CTFEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.url,
    required this.logoUrl,
    required this.format,
    required this.ctfTimeUrl,
    required this.isOnsite,
    required this.isVotingEnabled,
    required this.isPublic,
    required this.startTime,
    required this.endTime,
    required this.duration,
    required this.weight,
    required this.tags,
    required this.organizers,
    required this.restrictions,
    this.isBookmarked = false,
  });

  factory CTFEvent.fromJson(Map<String, dynamic> json) {
    try {
      // Parse dates
      final DateTime startTime = _parseDateTime(json['start']);
      final DateTime endTime = _parseDateTime(json['finish']);
      
      // Calculate duration in hours
      final int duration = _calculateDuration(startTime, endTime);
      
      // Parse logo URL
      String logoUrl = '';
      if (json['logo'] != null && json['logo'].toString().isNotEmpty) {
        logoUrl = json['logo'].toString();
      }
      
      // Parse organizers
      final List<Organizer> organizers = [];
      if (json['organizers'] != null) {
        for (var org in json['organizers']) {
          organizers.add(Organizer.fromJson(org));
        }
      }
      
      // Parse format and weight
      String format = json['format'] ?? '';
      double weight = 0.0;
      if (json['weight'] != null) {
        weight = double.tryParse(json['weight'].toString()) ?? 0.0;
      }
      
      // Parse restrictions
      final List<String> restrictions = [];
      if (json['restrictions'] != null && json['restrictions'].toString().isNotEmpty) {
        restrictions.add(json['restrictions'].toString());
      }
      
      // Parse tags
      final List<String> tags = [];
      if (json['tags'] != null && json['tags'] is List) {
        for (var tag in json['tags']) {
          tags.add(tag.toString());
        }
      }
      
      return CTFEvent(
        id: json['id'] ?? 0,
        title: json['title'] ?? 'Unnamed Event',
        description: json['description'] ?? '',
        url: json['url'] ?? '',
        ctfTimeUrl: json['ctftime_url'] ?? '',
        logoUrl: logoUrl,
        startTime: startTime,
        endTime: endTime,
        duration: duration,
        format: format,
        weight: weight,
        isOnsite: json['onsite'] == true,
        organizers: organizers,
        tags: tags,
        isBookmarked: false,
        isVotingEnabled: json['voting'] == true,
        isPublic: json['public'] == true,
        restrictions: restrictions,
      );
    } catch (e) {
      // Return a default event if parsing fails
      return CTFEvent(
        id: json['id'] ?? 0,
        title: json['title'] ?? 'Parsing Error',
        description: 'Error parsing event data',
        url: '',
        ctfTimeUrl: '',
        startTime: DateTime.now(),
        endTime: DateTime.now().add(const Duration(hours: 24)),
        duration: 24,
        format: '',
        isOnsite: false,
        weight: 0,
        isBookmarked: false,
        logoUrl: '',
        organizers: const [],
        tags: const [],
        isVotingEnabled: false,
        isPublic: true,
        restrictions: const [],
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'url': url,
      'logo': logoUrl,
      'format': format,
      'ctftime_url': ctfTimeUrl,
      'onsite': isOnsite,
      'voting_enabled': isVotingEnabled,
      'public': isPublic,
      'start': startTime.toIso8601String(),
      'finish': endTime.toIso8601String(),
      'duration': duration,
      'weight': weight,
      'tags': tags,
      'organizers': organizers.map((o) => o.toJson()).toList(),
      'restrictions': restrictions,
      'is_bookmarked': isBookmarked,
    };
  }

  CTFEvent copyWith({
    int? id,
    String? title,
    String? description,
    String? url,
    String? logoUrl,
    String? format,
    String? ctfTimeUrl,
    bool? isOnsite,
    bool? isVotingEnabled,
    bool? isPublic,
    DateTime? startTime,
    DateTime? endTime,
    int? duration,
    double? weight,
    List<String>? tags,
    List<Organizer>? organizers,
    List<String>? restrictions,
    bool? isBookmarked,
  }) {
    return CTFEvent(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      url: url ?? this.url,
      logoUrl: logoUrl ?? this.logoUrl,
      format: format ?? this.format,
      ctfTimeUrl: ctfTimeUrl ?? this.ctfTimeUrl,
      isOnsite: isOnsite ?? this.isOnsite,
      isVotingEnabled: isVotingEnabled ?? this.isVotingEnabled,
      isPublic: isPublic ?? this.isPublic,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      duration: duration ?? this.duration,
      weight: weight ?? this.weight,
      tags: tags ?? this.tags,
      organizers: organizers ?? this.organizers,
      restrictions: restrictions ?? this.restrictions,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }

  // Helper method to parse DateTime from various formats
  static DateTime _parseDateTime(dynamic dateValue) {
    if (dateValue == null) {
      return DateTime.now();
    }
    
    if (dateValue is String) {
      return DateTime.parse(dateValue);
    } else if (dateValue is int) {
      return DateTime.fromMillisecondsSinceEpoch(dateValue * 1000);
    }
    
    return DateTime.now();
  }
  
  // Helper method to calculate duration in hours
  static int _calculateDuration(DateTime start, DateTime end) {
    final difference = end.difference(start);
    return difference.inHours;
  }
}

class Organizer {
  final int id;
  final String name;
  final String? country;

  Organizer({
    required this.id,
    required this.name,
    this.country,
  });

  factory Organizer.fromJson(Map<String, dynamic> json) {
    return Organizer(
      id: json['id'] ?? 0,
      name: json['name'] ?? 'Unknown Organizer',
      country: json['country'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'country': country,
    };
  }
} 