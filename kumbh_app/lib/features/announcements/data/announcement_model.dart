class AnnouncementModel {
  final int id;
  final String title;
  final String content;
  final String priority; // CRITICAL, IMPORTANT, NORMAL
  final String category; // SAFETY, TRAFFIC, EVENTS, EMERGENCY, GENERAL, INFRASTRUCTURE
  final String targetGroup;
  final String publishedAt;
  final String? expiresAt;
  final String sourceName;
  final String? sourceUrl;
  final String sourceType; // OFFICIAL_GOVERNMENT, INDEPENDENT_PUBLISHER, VERIFIED_SUPPORTING
  final String? documentUrl;
  final String? contentHash;
  final int version;
  final bool isRead;

  AnnouncementModel({
    required this.id,
    required this.title,
    required this.content,
    required this.priority,
    required this.category,
    required this.targetGroup,
    required this.publishedAt,
    this.expiresAt,
    required this.sourceName,
    this.sourceUrl,
    this.sourceType = 'OFFICIAL_GOVERNMENT',
    this.documentUrl,
    this.contentHash,
    required this.version,
    this.isRead = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'priority': priority,
      'category': category,
      'target_group': targetGroup,
      'published_at': publishedAt,
      'expires_at': expiresAt,
      'source_name': sourceName,
      'source_url': sourceUrl,
      'source_type': sourceType,
      'document_url': documentUrl,
      'content_hash': contentHash,
      'version': version,
      'is_read': isRead ? 1 : 0,
    };
  }

  factory AnnouncementModel.fromMap(Map<String, dynamic> map) {
    return AnnouncementModel(
      id: map['id'] as int? ?? 0,
      title: map['title'] as String? ?? 'Notice',
      content: map['content'] as String? ?? '',
      priority: map['priority'] as String? ?? 'NORMAL',
      category: map['category'] as String? ?? 'GENERAL',
      targetGroup: map['target_group'] as String? ?? 'ALL',
      publishedAt: map['published_at'] as String? ?? DateTime.now().toIso8601String(),
      expiresAt: map['expires_at'] as String?,
      sourceName: map['source_name'] as String? ?? 'Kumbh Disaster Control Command',
      sourceUrl: map['source_url'] as String?,
      sourceType: map['source_type'] as String? ?? 'OFFICIAL_GOVERNMENT',
      documentUrl: map['document_url'] as String?,
      contentHash: map['content_hash'] as String?,
      version: map['version'] as int? ?? 1,
      isRead: (map['is_read'] as int? ?? 0) == 1,
    );
  }

  AnnouncementModel copyWith({
    bool? isRead,
    String? title,
    String? content,
    String? priority,
    String? category,
    String? documentUrl,
  }) {
    return AnnouncementModel(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      targetGroup: targetGroup,
      publishedAt: publishedAt,
      expiresAt: expiresAt,
      sourceName: sourceName,
      sourceUrl: sourceUrl,
      sourceType: sourceType,
      documentUrl: documentUrl ?? this.documentUrl,
      contentHash: contentHash,
      version: version,
      isRead: isRead ?? this.isRead,
    );
  }
}
