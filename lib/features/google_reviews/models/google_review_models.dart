// ============================================================
// GOOGLE REVIEWS MODELS (web: pages/Gmb/Review.jsx, redux/api/gbpApi.js)
// Fields from gian models/localSeo.model.ts: the test account has no listing,
// so real JSON is not checked yet.
// ============================================================

import 'package:intl/intl.dart';

String _str(dynamic value) => value?.toString().trim() ?? '';

double? _double(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse(_str(value));

int? _int(dynamic value) =>
    value is num ? value.toInt() : int.tryParse(_str(value));

DateTime? _date(dynamic value) => DateTime.tryParse(_str(value))?.toLocal();

/// Value sent to the server, label shown on the chip
const reviewFilters = [
  ('unreplied', 'Needs reply'),
  ('all', 'All'),
  ('negative', '1 to 3 stars'),
  ('positive', '4 and 5 stars'),
  ('replied', 'Replied'),
];

const reviewTones = [
  ('professional', 'Professional'),
  ('friendly', 'Friendly'),
  ('luxury', 'Luxury'),
];

/// One Google Business Profile listing
class GbpLocation {
  const GbpLocation({
    required this.locationId,
    required this.locationName,
    this.place = '',
    this.averageRating,
    this.totalReviewCount,
  });

  final String locationId;
  final String locationName;
  final String place;
  final double? averageRating;
  final int? totalReviewCount;

  factory GbpLocation.fromJson(Map<String, dynamic> json) {
    final address = json['address'];
    final parts = address is Map
        ? [_str(address['locality']), _str(address['administrativeArea'])]
        : const <String>[];

    return GbpLocation(
      locationId: _str(json['locationId']),
      locationName: _str(json['locationName']),
      place: parts.where((e) => e.isNotEmpty).join(', '),
      averageRating: _double(json['averageRating']),
      totalReviewCount: _int(json['totalReviewCount']),
    );
  }

  String get ratingLabel =>
      (averageRating ?? 0) > 0 ? averageRating!.toStringAsFixed(1) : '–';

  String get reviewsLabel => totalReviewCount?.toString() ?? '–';
}

class GbpReview {
  const GbpReview({
    required this.reviewId,
    required this.reviewerName,
    this.photoUrl = '',
    this.stars = 0,
    this.comment = '',
    this.createTime,
    this.hasReply = false,
    this.replyComment = '',
    this.aiReplyDraft = '',
    this.isAutoReplied = false,
  });

  final String reviewId;
  final String reviewerName;
  final String photoUrl;
  final int stars;
  final String comment;
  final DateTime? createTime;
  final bool hasReply;
  final String replyComment;
  final String aiReplyDraft;
  final bool isAutoReplied;

  static const _stars = {'ONE': 1, 'TWO': 2, 'THREE': 3, 'FOUR': 4, 'FIVE': 5};

  factory GbpReview.fromJson(Map<String, dynamic> json) {
    final name = _str(json['reviewerDisplayName']);

    return GbpReview(
      reviewId: _str(json['reviewId']),
      reviewerName: name.isEmpty ? 'Google user' : name,
      photoUrl: _str(json['reviewerPhotoUrl']),
      stars: _stars[_str(json['starRating']).toUpperCase()] ?? 0,
      comment: _str(json['comment']),
      createTime: _date(json['createTime']),
      hasReply: json['hasReply'] == true,
      replyComment: _str(json['replyComment']),
      aiReplyDraft: _str(json['aiReplyDraft']),
      isAutoReplied: json['isAutoReplied'] == true,
    );
  }

  bool get needsCare => !hasReply && stars <= 3;

  String get timeAgo {
    final at = createTime;
    if (at == null) return '';

    final diff = DateTime.now().difference(at);
    if (diff.inMinutes < 60) return 'Just now';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays < 7) return '${diff.inDays} d ago';
    return DateFormat('d MMM yyyy').format(at);
  }

  GbpReview withDraft(String draft) => GbpReview(
    reviewId: reviewId,
    reviewerName: reviewerName,
    photoUrl: photoUrl,
    stars: stars,
    comment: comment,
    createTime: createTime,
    hasReply: hasReply,
    replyComment: replyComment,
    aiReplyDraft: draft,
    isAutoReplied: isAutoReplied,
  );

  GbpReview withReply(String reply) => GbpReview(
    reviewId: reviewId,
    reviewerName: reviewerName,
    photoUrl: photoUrl,
    stars: stars,
    comment: comment,
    createTime: createTime,
    hasReply: true,
    replyComment: reply,
    isAutoReplied: isAutoReplied,
  );
}

class GbpReviewPage {
  const GbpReviewPage({
    this.reviews = const [],
    this.total = 0,
    this.totalPages = 1,
  });

  final List<GbpReview> reviews;
  final int total;
  final int totalPages;

  factory GbpReviewPage.fromJson(dynamic json) {
    if (json is! Map) return const GbpReviewPage();

    final data = json['data'];
    final pagination = json['pagination'];

    return GbpReviewPage(
      reviews: data is List
          ? data
                .whereType<Map>()
                .map((e) => GbpReview.fromJson(Map<String, dynamic>.from(e)))
                .where((e) => e.reviewId.isNotEmpty)
                .toList()
          : const [],
      total: pagination is Map ? _int(pagination['total']) ?? 0 : 0,
      totalPages: pagination is Map ? _int(pagination['totalPages']) ?? 1 : 1,
    );
  }
}

/// What the AI does on its own for one listing
class GbpAutopilot {
  const GbpAutopilot({
    this.enabled = false,
    this.minStars = 4,
    this.tone = 'professional',
    this.signature = '',
  });

  final bool enabled;
  final int minStars;
  final String tone;
  final String signature;

  factory GbpAutopilot.fromJson(Map<String, dynamic> json) {
    final tone = _str(json['autoReplyTone']);

    return GbpAutopilot(
      enabled: json['autoReplyEnabled'] == true,
      minStars: _int(json['autoReplyMinStars']) ?? 4,
      tone: tone.isEmpty ? 'professional' : tone,
      signature: _str(json['autoReplySignature']),
    );
  }

  /// Applies the same fields that are sent to the server
  GbpAutopilot merged(Map<String, dynamic> changes) => GbpAutopilot.fromJson({
    'autoReplyEnabled': enabled,
    'autoReplyMinStars': minStars,
    'autoReplyTone': tone,
    'autoReplySignature': signature,
    ...changes,
  });
}
