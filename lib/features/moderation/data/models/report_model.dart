enum ReportContentType {
  product,
  chatMessage,
  user,
  seller,
  review,
}

enum ReportReason {
  inappropriateContent,
  harassmentOrAbuse,
  spamOrScam,
  counterfeitOrMisleading,
  hateSpeech,
  intellectualProperty,
  other;

  String get displayName {
    switch (this) {
      case ReportReason.inappropriateContent:
        return 'Inappropriate or Obscene Content';
      case ReportReason.harassmentOrAbuse:
        return 'Harassment, Bullying, or Threats';
      case ReportReason.spamOrScam:
        return 'Spam, Fraud, or Scam';
      case ReportReason.counterfeitOrMisleading:
        return 'Counterfeit or Misleading Item';
      case ReportReason.hateSpeech:
        return 'Hate Speech or Discrimination';
      case ReportReason.intellectualProperty:
        return 'Intellectual Property Violation';
      case ReportReason.other:
        return 'Other Violation';
    }
  }
}

class ContentReport {
  final String? id;
  final String reporterId;
  final String targetId;
  final ReportContentType contentType;
  final ReportReason reason;
  final String? details;
  final DateTime createdAt;

  ContentReport({
    this.id,
    required this.reporterId,
    required this.targetId,
    required this.contentType,
    required this.reason,
    this.details,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'reporter_id': reporterId,
      'target_id': targetId,
      'content_type': contentType.name,
      'reason': reason.name,
      'reason_display': reason.displayName,
      'details': details,
      'created_at': createdAt.toIso8601String(),
      'status': 'pending_review',
    };
  }
}
