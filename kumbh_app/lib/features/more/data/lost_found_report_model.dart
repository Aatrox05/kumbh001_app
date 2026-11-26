class LostFoundReport {
  final int? id;
  final int? serverId;
  final String? clientReferenceId;
  final String name;
  final int age;
  final String gender;
  final String location;
  final String contact;
  final String description;
  final bool isLost;
  final bool synced;
  final String status; // 'WAITING_TO_UPLOAD', 'PENDING_REVIEW', 'APPROVED', 'REJECTED', 'RESOLVED'
  final String? imageBase64;
  final String? imageUrl;
  final DateTime? createdAt;

  LostFoundReport({
    this.id,
    this.serverId,
    this.clientReferenceId,
    required this.name,
    required this.age,
    required this.gender,
    required this.location,
    required this.contact,
    required this.description,
    required this.isLost,
    this.synced = false,
    this.status = 'WAITING_TO_UPLOAD',
    this.imageBase64,
    this.imageUrl,
    this.createdAt,
  });

  LostFoundReport copyWith({
    int? id,
    int? serverId,
    String? clientReferenceId,
    String? name,
    int? age,
    String? gender,
    String? location,
    String? contact,
    String? description,
    bool? isLost,
    bool? synced,
    String? status,
    String? imageBase64,
    String? imageUrl,
    DateTime? createdAt,
  }) {
    return LostFoundReport(
      id: id ?? this.id,
      serverId: serverId ?? this.serverId,
      clientReferenceId: clientReferenceId ?? this.clientReferenceId,
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      location: location ?? this.location,
      contact: contact ?? this.contact,
      description: description ?? this.description,
      isLost: isLost ?? this.isLost,
      synced: synced ?? this.synced,
      status: status ?? this.status,
      imageBase64: imageBase64 ?? this.imageBase64,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'name': name,
      'age': age,
      'gender': gender,
      'location': location,
      'contact': contact,
      'description': description,
      'is_lost': isLost ? 1 : 0,
      'synced': synced ? 1 : 0,
      'status': status,
      'image_base64': imageBase64,
      'image_url': imageUrl,
      'server_id': serverId,
      'client_reference_id': clientReferenceId,
      'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  /// Map suitable for sending to the backend API
  Map<String, dynamic> toApiPayload() {
    return {
      'client_reference_id': clientReferenceId,
      'report_type': isLost ? 'MISSING_PERSON' : 'FOUND_PERSON',
      'name': name,
      'person_or_item_name': name,
      'age': age,
      'gender': gender,
      'location': location,
      'last_seen_location': location,
      'contact': contact,
      'contact_phone': contact,
      'description': description,
      'is_lost': isLost ? 1 : 0,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'image_url': imageUrl,
      if (imageBase64 != null && imageBase64!.isNotEmpty) 'image_base64': imageBase64,
    };
  }

  factory LostFoundReport.fromMap(Map<String, dynamic> map) {
    return LostFoundReport(
      id: map['id'] as int?,
      serverId: map['server_id'] as int?,
      clientReferenceId: map['client_reference_id'] as String?,
      name: map['name'] as String? ?? '',
      age: (map['age'] as num?)?.toInt() ?? 0,
      gender: map['gender'] as String? ?? '',
      location: map['location'] as String? ?? '',
      contact: map['contact'] as String? ?? '',
      description: map['description'] as String? ?? '',
      isLost: (map['is_lost'] as int? ?? 0) == 1,
      synced: (map['synced'] as int? ?? 0) == 1,
      status: map['status'] as String? ?? ((map['synced'] == 1) ? 'PENDING_REVIEW' : 'WAITING_TO_UPLOAD'),
      imageBase64: map['image_base64'] as String?,
      imageUrl: map['image_url'] as String?,
      createdAt: map['created_at'] != null ? DateTime.tryParse(map['created_at'] as String) : null,
    );
  }
}
