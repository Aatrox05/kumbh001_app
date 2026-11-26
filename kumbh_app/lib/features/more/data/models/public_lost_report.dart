import 'package:intl/intl.dart';

class PublicLostReport {
  final int id;
  final String reportType;
  final String personOrItemName;
  final String description;
  final int? age;
  final String? gender;
  final String lastSeenLocation;
  final String? imageUrl;
  final String status;
  final DateTime? createdAt;

  const PublicLostReport({
    required this.id,
    required this.reportType,
    required this.personOrItemName,
    required this.description,
    this.age,
    this.gender,
    required this.lastSeenLocation,
    this.imageUrl,
    required this.status,
    this.createdAt,
  });

  String get displayTitle {
    if (isPerson && age != null && age! > 0) {
      return '$personOrItemName , $age Year Old';
    }
    return personOrItemName;
  }

  String get categoryBadge {
    final norm = reportType.toUpperCase().replaceAll(' ', '_');
    switch (norm) {
      case 'MISSING_PERSON':
        return 'Missing Person';
      case 'FOUND_PERSON':
        return 'Found Person';
      case 'LOST_ITEM':
        return 'Lost Item';
      case 'FOUND_ITEM':
        return 'Found Item';
      default:
        return reportType;
    }
  }

  bool get isPerson {
    final norm = reportType.toUpperCase().replaceAll(' ', '_');
    return norm.contains('PERSON');
  }

  bool get isVerified {
    return status.toUpperCase() == 'APPROVED';
  }

  String get locationLabel {
    final norm = reportType.toUpperCase().replaceAll(' ', '_');
    if (norm == 'MISSING_PERSON') return 'Last seen at';
    if (norm == 'FOUND_PERSON') return 'Found at';
    if (norm == 'LOST_ITEM') return 'Last seen / lost at';
    if (norm == 'FOUND_ITEM') return 'Found at';
    return 'Location';
  }

  String get formattedReportedTime {
    if (createdAt == null) return timeAgo;
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(createdAt!.toLocal());
    return '$dateStr ($timeAgo)';
  }

  String get timeAgo {
    if (createdAt == null) return 'Recently';
    final diff = DateTime.now().difference(createdAt!);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours == 1) return '1 hour ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 30) return '${diff.inDays} days ago';
    return '${(diff.inDays / 30).floor()} months ago';
  }

  factory PublicLostReport.fromMap(Map<String, dynamic> map) {
    DateTime? parsedDate;
    if (map['created_at'] != null) {
      parsedDate = DateTime.tryParse(map['created_at'].toString());
    }

    int? parsedAge;
    if (map['age'] != null) {
      parsedAge = int.tryParse(map['age'].toString());
    }

    return PublicLostReport(
      id: map['id'] is int ? map['id'] as int : int.tryParse(map['id'].toString()) ?? 0,
      reportType: map['report_type'] as String? ?? 'MISSING_PERSON',
      personOrItemName: map['person_or_item_name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      age: parsedAge,
      gender: map['gender'] as String?,
      lastSeenLocation: map['last_seen_location'] as String? ?? '',
      imageUrl: map['image_url'] as String?,
      status: map['status'] as String? ?? 'APPROVED',
      createdAt: parsedDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'report_type': reportType,
      'person_or_item_name': personOrItemName,
      'description': description,
      'age': age,
      'gender': gender,
      'last_seen_location': lastSeenLocation,
      'image_url': imageUrl,
      'status': status,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}

