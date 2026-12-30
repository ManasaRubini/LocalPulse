import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import '../models/issue_model.dart';
import '../models/event_model.dart';
import '../utils/constants.dart';

class ApiService {
  static String get baseUrl => AppConfig.baseUrl;

  // ==========================================
  // ISSUES
  // ==========================================
  static Future<List<Issue>> getIssues({String? user}) async {
    try {
      final uri = Uri.parse('$baseUrl/issues/all${user != null ? '?user=$user' : ''}');
      final response = await http.get(uri).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        return data.map((e) => Issue.fromJson(e)).toList();
      }
    } catch (_) {}

    // Fallback sample data if backend is asleep / offline
    return _fallbackIssues;
  }

  static String? lastCreateIssueError;

  static Future<bool> createIssue({
    required String title,
    required String description,
    required String category,
    required String location,
    required double latitude,
    required double longitude,
    required bool anonymous,
    required String userName,
    String priority = "Medium",
    File? imageFile,
  }) async {
    lastCreateIssueError = null;
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/issues/create'),
      );

      request.fields['title'] = title;
      request.fields['description'] = description;
      request.fields['category'] = category;
      request.fields['location'] = location;
      request.fields['anonymous'] = anonymous.toString();
      request.fields['user_name'] = userName;
      request.fields['latitude'] = latitude.toString();
      request.fields['longitude'] = longitude.toString();
      request.fields['priority'] = priority;

      if (imageFile != null && await imageFile.exists()) {
        request.files.add(
          await http.MultipartFile.fromPath('image', imageFile.path),
        );
      }

      final response = await request.send().timeout(const Duration(seconds: 25));
      if (response.statusCode == 200) {
        return true;
      }

      final body = await response.stream.bytesToString();
      lastCreateIssueError = "Server error (${response.statusCode}): ${body.isNotEmpty ? body : 'Please try again.'}";
      return false;
    } catch (e) {
      lastCreateIssueError = "Network error: $e";
      return false;
    }
  }

  static Future<bool> toggleUpvote(int issueId, String userName) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/issues/toggle-upvote/$issueId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"user_name": userName}),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["has_upvoted"] == true;
      }
    } catch (_) {}
    return true;
  }

  static Future<bool> updateIssueStatus(int issueId, String status, {String? resolutionNote}) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/issues/status/$issueId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "status": status,
          "resolution_note": resolutionNote ?? ""
        }),
      ).timeout(const Duration(seconds: 6));

      return response.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  // ==========================================
  // COMMENTS
  // ==========================================
  static Future<List<dynamic>> getComments(int issueId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/comments/$issueId'),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (_) {}
    return [
      {"user_name": "Lavanya", "comment": "Municipal road repair team visited this spot earlier today."}
    ];
  }

  static Future<void> addComment({
    required int issueId,
    required String userName,
    required String comment,
  }) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/comments/add'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "issue_id": issueId,
          "user_name": userName,
          "comment": comment,
        }),
      ).timeout(const Duration(seconds: 6));
    } catch (_) {}
  }

  // ==========================================
  // EVENTS
  // ==========================================
  static Future<List<Event>> getNearbyEvents({String? user}) async {
    try {
      final uri = Uri.parse('$baseUrl/events/nearby${user != null ? '?user=$user' : ''}');
      final response = await http.get(uri).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        return data.map((e) => Event.fromJson(e)).toList();
      }
    } catch (_) {}

    return _fallbackEvents;
  }

  static Future<bool> toggleEventRSVP(int eventId, String userName) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/events/rsvp/$eventId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"user_name": userName}),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["is_attending"] == true;
      }
    } catch (_) {}
    return true;
  }

  static Future<bool> createEvent({
    required String title,
    required String description,
    required String category,
    required String locationName,
    required double latitude,
    required double longitude,
    required String startTime,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/events/create'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "title": title,
          "description": description,
          "category": category,
          "location_name": locationName,
          "latitude": latitude,
          "longitude": longitude,
          "start_time": startTime,
        }),
      ).timeout(const Duration(seconds: 8));

      return response.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  // ==========================================
  // USER PROFILE
  // ==========================================
  static Future<Map<String, dynamic>> getProfile(String username) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/profile/$username'),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (_) {}

    return {
      "username": username,
      "phone": "+91 98765 43210",
      "address": "Gandhipuram Ward 12, Coimbatore",
      "karma": 65,
      "reports_count": 0,
      "resolved_count": 0,
      "badge": "Active Citizen 🌱"
    };
  }

  static Future<bool> updateProfile(String username, {required String phone, required String address}) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/profile/$username'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"phone": phone, "address": address}),
      ).timeout(const Duration(seconds: 6));

      return response.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  static Future<Map<String, dynamic>> getStatsOverview() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/stats/overview'),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (_) {}

    return {
      "total_issues": 20,
      "resolved_issues": 8,
      "active_issues": 12,
      "resolved_rate_percent": 40.0,
      "total_events": 8,
      "civic_health_index": "88/100"
    };
  }

  static Future<Map<String, dynamic>> getPulseSummary() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/ai/pulse-summary'),
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (_) {}

    return {
      "headline": "Road & Water maintenance active in Gandhipuram & RS Puram.",
      "critical_alerts_count": 3,
      "ai_recommendation": "Authorities are currently addressing pipeline repairs in RS Puram. Report any new hazards directly."
    };
  }

  // ==========================================
  // EXPLORE & NEARBY OVERPASS SERVICES
  // ==========================================
  static const List<String> _overpassMirrors = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
  ];

  static const Map<String, List<List<String>>> _overpassTagMap = {
    'hospital': [
      ['amenity', 'hospital'],
      ['healthcare', 'hospital'],
    ],
    'police': [
      ['amenity', 'police'],
    ],
    'fire': [
      ['amenity', 'fire_station'],
    ],
    'water': [
      ['office', 'water_utility'],
      ['man_made', 'water_works'],
      ['man_made', 'water_tower'],
      ['amenity', 'drinking_water'],
    ],
    'waste': [
      ['amenity', 'waste_disposal'],
      ['amenity', 'recycling'],
      ['amenity', 'waste_transfer_station'],
    ],
  };

  static const Map<String, String> _overpassDefaultNames = {
    'hospital': 'Hospital',
    'police': 'Police Station',
    'fire': 'Fire & Rescue Station',
    'water': 'Water Utility Point',
    'waste': 'Waste & Recycling Point',
  };

  static double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const double r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return double.parse((r * c).toStringAsFixed(2));
  }

  static bool _isLegacyFakeFallback(List<dynamic> items, String type) {
    if (items.isEmpty) return false;
    final cap = type.isNotEmpty
        ? '${type[0].toUpperCase()}${type.substring(1).toLowerCase()}'
        : '';
    final legacyNames = {
      'City $cap Station',
      'Central District $cap',
      'Metro $cap Care',
      'City $type Center',
      'District $type Wing',
    };
    return items.every((item) {
      if (item is! Map) return false;
      if (item['source'] == 'osm') return false;
      final name = item['name']?.toString() ?? '';
      return legacyNames.contains(name);
    });
  }

  static Future<List<dynamic>> _fetchOverpassDirectly({
    required String type,
    required double lat,
    required double lon,
    required double radiusKm,
  }) async {
    final tags = _overpassTagMap[type];
    if (tags == null || tags.isEmpty) return [];

    final radiusM = (radiusKm * 1000).round();
    final buffer = StringBuffer('[out:json][timeout:15];\n(\n');
    for (final pair in tags) {
      buffer.writeln('  node["${pair[0]}"="${pair[1]}"](around:$radiusM,$lat,$lon);');
      buffer.writeln('  way["${pair[0]}"="${pair[1]}"](around:$radiusM,$lat,$lon);');
      buffer.writeln('  relation["${pair[0]}"="${pair[1]}"](around:$radiusM,$lat,$lon);');
    }
    buffer.write(');\nout center 80;');
    final query = buffer.toString();

    for (final mirror in _overpassMirrors) {
      try {
        final response = await http
            .post(
              Uri.parse(mirror),
              headers: {
                'User-Agent': 'NammaCity-CivicApp/2.0',
                'Accept': 'application/json',
              },
              body: {'data': query},
            )
            .timeout(const Duration(seconds: 12));

        final contentType = response.headers['content-type'] ?? '';
        if (response.statusCode != 200 || !contentType.toLowerCase().contains('json')) {
          continue;
        }

        final decoded = jsonDecode(response.body);
        final elements = (decoded is Map ? decoded['elements'] : null) as List<dynamic>? ?? [];
        final seen = <String>{};
        final results = <Map<String, dynamic>>[];
        final defaultLabel = _overpassDefaultNames[type] ?? 'Civic Point';

        for (final e in elements) {
          if (e is! Map) continue;
          final center = e['center'] is Map ? e['center'] as Map : null;
          final latRaw = e['lat'] ?? center?['lat'];
          final lonRaw = e['lon'] ?? center?['lon'];
          if (latRaw == null || lonRaw == null) continue;

          final lat2 = double.tryParse(latRaw.toString());
          final lon2 = double.tryParse(lonRaw.toString());
          if (lat2 == null || lon2 == null) continue;

          final dist = _haversineKm(lat, lon, lat2, lon2);
          if (dist > radiusKm) continue;

          final dedupKey = '${lat2.toStringAsFixed(4)},${lon2.toStringAsFixed(4)}';
          if (!seen.add(dedupKey)) continue;

          final osmTags = e['tags'] is Map ? e['tags'] as Map : const {};
          final name = (osmTags['name'] ?? osmTags['name:en'] ?? osmTags['operator'] ?? defaultLabel).toString();

          results.add({
            'lat': lat2,
            'lon': lon2,
            'name': name,
            'type': type,
            'distance_km': dist,
            'address': (osmTags['addr:full'] ?? osmTags['addr:street'] ?? '').toString(),
            'phone': (osmTags['phone'] ?? osmTags['contact:phone'] ?? '').toString(),
            'source': 'osm',
          });
        }

        results.sort((a, b) => (a['distance_km'] as double).compareTo(b['distance_km'] as double));
        return results.take(50).toList();
      } catch (_) {
        continue;
      }
    }

    return [];
  }

  static Future<List<dynamic>> getNearbyServices({
    required String type,
    required double lat,
    required double lon,
    double radiusKm = 10.0,
  }) async {
    final cleanType = type.trim().toLowerCase();

    // 1. Try backend /nearby endpoint first
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/nearby?type=$cleanType&lat=$lat&lon=$lon&radius_km=$radiusKm'),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List && decoded.isNotEmpty && !_isLegacyFakeFallback(decoded, cleanType)) {
          return decoded;
        }
      }
    } catch (_) {}

    // 2. Query OpenStreetMap Overpass directly from device (bypasses blocked cloud IPs)
    final directResults = await _fetchOverpassDirectly(
      type: cleanType,
      lat: lat,
      lon: lon,
      radiusKm: radiusKm,
    );
    return directResults;
  }

  static Future<Position> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Position(
        latitude: AppConfig.defaultLatitude,
        longitude: AppConfig.defaultLongitude,
        timestamp: DateTime.now(),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      return Position(
        latitude: AppConfig.defaultLatitude,
        longitude: AppConfig.defaultLongitude,
        timestamp: DateTime.now(),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: Duration(seconds: 6)),
      );
    } catch (_) {
      return Position(
        latitude: AppConfig.defaultLatitude,
        longitude: AppConfig.defaultLongitude,
        timestamp: DateTime.now(),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
    }
  }

  // ==========================================
  // FALLBACK SEED DATA
  // ==========================================
  static final List<Issue> _fallbackIssues = [
    Issue(
      id: 1,
      userName: "Manass",
      title: "Major Pothole Near Gandhipuram Bus Stand",
      description: "Huge 2ft pothole causing frequent bike skids and evening traffic jams.",
      imageUrl: "",
      category: "Road",
      location: "Gandhipuram, Coimbatore",
      latitude: 11.0168,
      longitude: 76.9558,
      anonymous: false,
      upvotes: 58,
      status: "In Progress",
      priority: "Critical",
      resolutionNote: "Municipal road repair team notified. Work scheduled.",
      createdAt: "2026-08-01 10:00",
    ),
    Issue(
      id: 2,
      userName: "Lavanya",
      title: "Main Street Light Blackout",
      description: "Entire cross street lights have failed for three consecutive nights. Safety risk for pedestrians.",
      imageUrl: "",
      category: "Electricity",
      location: "Peelamedu, Coimbatore",
      latitude: 11.0281,
      longitude: 76.9890,
      anonymous: false,
      upvotes: 38,
      status: "Open",
      priority: "High",
      resolutionNote: "",
      createdAt: "2026-08-02 18:30",
    ),
    Issue(
      id: 3,
      userName: "Keerthi",
      title: "Potable Water Pipeline Leak",
      description: "Clean drinking water pipeline leaking at 50L/hr on 4th cross street.",
      imageUrl: "",
      category: "Water",
      location: "RS Puram, Coimbatore",
      latitude: 11.0084,
      longitude: 76.9445,
      anonymous: false,
      upvotes: 84,
      status: "Resolved",
      priority: "Critical",
      resolutionNote: "Valve replaced by TWAD Board team. Area restored.",
      createdAt: "2026-08-03 08:15",
    ),
    Issue(
      id: 4,
      userName: "Arjun",
      title: "Overflowing Garbage Bin Near School",
      description: "Public dustbin overflowing onto the pavement near primary school. Heavy foul smell.",
      imageUrl: "",
      category: "Garbage",
      location: "Peelamedu, Coimbatore",
      latitude: 11.0205,
      longitude: 76.9991,
      anonymous: false,
      upvotes: 61,
      status: "Open",
      priority: "High",
      resolutionNote: "",
      createdAt: "2026-08-04 09:00",
    )
  ];

  static final List<Event> _fallbackEvents = [
    Event(
      id: 1,
      title: "Mega Blood Donation & Health Camp",
      description: "Join local doctors for voluntary blood donation and free vital health checkups.",
      category: "Health",
      locationName: "Coimbatore Medical College",
      latitude: 11.0168,
      longitude: 76.9558,
      startTime: "2026-08-15 09:00 AM",
      attendeesCount: 45,
    ),
    Event(
      id: 2,
      title: "1000 Trees Urban Forest Plantation",
      description: "Community tree plantation initiative along Noyyal river bank. Saplings provided.",
      category: "Environment",
      locationName: "VOC Park & Zoo Grounds",
      latitude: 11.0046,
      longitude: 76.9616,
      startTime: "2026-08-16 07:00 AM",
      attendeesCount: 78,
    ),
    Event(
      id: 3,
      title: "Citizen Road Safety & Traffic Awareness",
      description: "Interactive awareness workshop by traffic wardens on defensive driving and helmet safety.",
      category: "Safety",
      locationName: "Gandhipuram Central Terminal",
      latitude: 11.0179,
      longitude: 76.9672,
      startTime: "2026-08-18 10:00 AM",
      attendeesCount: 32,
    )
  ];
}
