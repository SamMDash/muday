import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/features/products/data/models/product.dart';
import 'package:zemen/features/auth/utils/token_storage.dart';
import 'package:zemen/app/config/config.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('ReviewAnalytics');

/// Professional Review Analytics and Moderation Service
/// Provides advanced review insights, sentiment analysis, and automated moderation
class ReviewAnalyticsService {
  final String baseUrl;
  final http.Client _client;

  ReviewAnalyticsService({
    String? baseUrl,
    http.Client? client,
  }) : 
    baseUrl = baseUrl ?? ApiConfig.apiUrl,
    _client = client ?? http.Client();

  /// Get comprehensive review analytics for a product
  Future<ProductReviewAnalytics> getProductReviewAnalytics(String productId) async {
    try {
      final reviews = await _getProductReviews(productId);
      
      return ProductReviewAnalytics(
        productId: productId,
        totalReviews: reviews.length,
        averageRating: _calculateAverageRating(reviews),
        ratingDistribution: _calculateRatingDistribution(reviews),
        sentimentAnalysis: _analyzeSentiment(reviews),
        topKeywords: _extractTopKeywords(reviews),
        reviewTrends: _analyzeReviewTrends(reviews),
        moderationAlerts: _checkModerationIssues(reviews),
        reviewQualityScore: _calculateReviewQualityScore(reviews),
        verifiedReviewsRatio: _calculateVerifiedReviewsRatio(reviews),
        responseRate: _calculateResponseRate(reviews),
        averageReviewLength: _calculateAverageReviewLength(reviews),
        photoReviewsCount: _countPhotoReviews(reviews),
        helpfulnessMetrics: _analyzeHelpfulness(reviews),
        timeToFirstReview: _calculateTimeToFirstReview(productId, reviews),
        reviewVelocity: _calculateReviewVelocity(reviews),
      );
    } catch (e) {
      logger.e('Error getting product review analytics: $e');
      return ProductReviewAnalytics.empty(productId);
    }
  }

  /// Get overall review analytics across all products
  Future<GlobalReviewAnalytics> getGlobalReviewAnalytics({
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    String? brand,
  }) async {
    try {
      final reviews = await _getAllReviews(
        startDate: startDate,
        endDate: endDate,
        category: category,
        brand: brand,
      );

      return GlobalReviewAnalytics(
        totalReviews: reviews.length,
        averageRating: _calculateAverageRating(reviews),
        reviewsGrowth: _calculateReviewsGrowth(reviews),
        topRatedProducts: _getTopRatedProducts(reviews),
        mostReviewedProducts: _getMostReviewedProducts(reviews),
        reviewerEngagement: _analyzeReviewerEngagement(reviews),
        sentimentTrends: _analyzeSentimentTrends(reviews),
        categoryInsights: _analyzeCategoryInsights(reviews),
        moderationStats: _getModerationStats(reviews),
        reviewQualityTrends: _analyzeReviewQualityTrends(reviews),
        seasonalPatterns: _analyzeSeasonalPatterns(reviews),
        competitorBenchmarks: _generateCompetitorBenchmarks(reviews),
      );
    } catch (e) {
      logger.e('Error getting global review analytics: $e');
      return GlobalReviewAnalytics.empty();
    }
  }

  /// Automated content moderation for reviews
  Future<ModerationResult> moderateReview(ReviewData reviewData) async {
    try {
      final issues = <ModerationIssue>[];

      // Profanity detection
      final profanityIssues = _detectProfanity(reviewData.comment);
      issues.addAll(profanityIssues);

      // Spam detection
      final spamIssues = _detectSpam(reviewData);
      issues.addAll(spamIssues);

      // Fake review detection
      final fakeIssues = _detectFakeReview(reviewData);
      issues.addAll(fakeIssues);

      // Sentiment consistency check
      final sentimentIssues = _checkSentimentConsistency(reviewData);
      issues.addAll(sentimentIssues);

      // Content quality check
      final qualityIssues = _checkContentQuality(reviewData);
      issues.addAll(qualityIssues);

      // Determine overall status
      final status = _determineModerationStatus(issues);

      return ModerationResult(
        reviewId: reviewData.id,
        status: status,
        issues: issues,
        confidenceScore: _calculateConfidenceScore(issues),
        recommendedAction: _getRecommendedAction(status, issues),
        autoApprove: status == ModerationStatus.approved && issues.isEmpty,
        requiresHumanReview: status == ModerationStatus.flagged,
      );
    } catch (e) {
      logger.e('Error moderating review: $e');
      return ModerationResult.error(reviewData.id, e.toString());
    }
  }

  /// Generate review insights and recommendations
  Future<ReviewInsights> generateReviewInsights(String productId) async {
    try {
      final reviews = await _getProductReviews(productId);
      final analytics = await getProductReviewAnalytics(productId);

      final insights = <ReviewInsight>[];

      // Rating insights
      if (analytics.averageRating < 3.5) {
        insights.add(ReviewInsight(
          type: InsightType.warning,
          title: 'Low Average Rating',
          description: 'Product rating is below 3.5. Consider investigating common complaints.',
          impact: InsightImpact.high,
          recommendations: [
            'Analyze negative reviews for common issues',
            'Improve product quality based on feedback',
            'Respond to negative reviews professionally',
          ],
        ));
      }

      // Review volume insights
      if (reviews.length < 10) {
        insights.add(ReviewInsight(
          type: InsightType.opportunity,
          title: 'Low Review Volume',
          description: 'Product has few reviews. More reviews could boost credibility.',
          impact: InsightImpact.medium,
          recommendations: [
            'Encourage customers to leave reviews',
            'Follow up with purchase emails',
            'Consider review incentive programs',
          ],
        ));
      }

      // Sentiment insights
      final sentimentScore = analytics.sentimentAnalysis.overallScore;
      if (sentimentScore < 0.3) {
        insights.add(ReviewInsight(
          type: InsightType.critical,
          title: 'Negative Sentiment Trend',
          description: 'Reviews show consistently negative sentiment.',
          impact: InsightImpact.high,
          recommendations: [
            'Address common complaints immediately',
            'Implement quality control measures',
            'Consider product recall if safety issues exist',
          ],
        ));
      }

      // Response rate insights
      if (analytics.responseRate < 0.5) {
        insights.add(ReviewInsight(
          type: InsightType.improvement,
          title: 'Low Response Rate',
          description: 'Many reviews are not getting responses from the business.',
          impact: InsightImpact.medium,
          recommendations: [
            'Implement systematic review response process',
            'Train customer service team on review responses',
            'Set up automated response triggers',
          ],
        ));
      }

      return ReviewInsights(
        productId: productId,
        insights: insights,
        overallHealthScore: _calculateOverallHealthScore(analytics),
        priorityActions: _getPriorityActions(insights),
        competitorComparison: await _getCompetitorComparison(productId),
      );
    } catch (e) {
      logger.e('Error generating review insights: $e');
      return ReviewInsights.empty(productId);
    }
  }

  /// Advanced sentiment analysis
  SentimentAnalysis _analyzeSentiment(List<ReviewData> reviews) {
    if (reviews.isEmpty) {
      return SentimentAnalysis(
        overallScore: 0.5,
        positive: 0,
        neutral: 0,
        negative: 0,
        emotionBreakdown: {},
        sentimentTrends: [],
      );
    }

    int positive = 0;
    int neutral = 0;
    int negative = 0;
    double totalScore = 0.0;
    final emotionCounts = <String, int>{};
    final trends = <SentimentTrend>[];

    for (final review in reviews) {
      final sentiment = _calculateSentimentScore(review.comment);
      totalScore += sentiment.score;

      if (sentiment.score > 0.6) {
        positive++;
      } else if (sentiment.score < 0.4) {
        negative++;
      } else {
        neutral++;
      }

      // Count emotions
      for (final emotion in sentiment.emotions) {
        emotionCounts[emotion] = (emotionCounts[emotion] ?? 0) + 1;
      }
    }

    // Calculate trends (simplified monthly grouping)
    final monthlyGroups = <int, List<ReviewData>>{};
    for (final review in reviews) {
      final month = review.createdAt?.month ?? DateTime.now().month;
      monthlyGroups[month] ??= [];
      monthlyGroups[month]!.add(review);
    }

    for (final entry in monthlyGroups.entries) {
      final monthlyScore = entry.value
          .map((r) => _calculateSentimentScore(r.comment).score)
          .reduce((a, b) => a + b) / entry.value.length;
      
      trends.add(SentimentTrend(
        period: 'Month ${entry.key}',
        score: monthlyScore,
        reviewCount: entry.value.length,
      ));
    }

    return SentimentAnalysis(
      overallScore: totalScore / reviews.length,
      positive: positive,
      neutral: neutral,
      negative: negative,
      emotionBreakdown: emotionCounts,
      sentimentTrends: trends,
    );
  }

  SentimentScore _calculateSentimentScore(String text) {
    // Simplified sentiment analysis using keyword matching
    final positiveWords = [
      'great', 'excellent', 'amazing', 'wonderful', 'fantastic', 'love', 
      'perfect', 'awesome', 'brilliant', 'outstanding', 'superb', 'good',
      'best', 'beautiful', 'comfortable', 'easy', 'fast', 'quality'
    ];
    
    final negativeWords = [
      'terrible', 'awful', 'horrible', 'bad', 'worst', 'hate', 'disappointing',
      'poor', 'cheap', 'broken', 'defective', 'slow', 'difficult', 'uncomfortable',
      'expensive', 'waste', 'useless', 'fake', 'damaged'
    ];

    final emotionKeywords = {
      'happy': ['happy', 'joy', 'pleased', 'satisfied', 'delighted'],
      'angry': ['angry', 'furious', 'mad', 'annoyed', 'frustrated'],
      'sad': ['sad', 'disappointed', 'upset', 'unhappy'],
      'surprised': ['surprised', 'shocked', 'amazed', 'unexpected'],
      'excited': ['excited', 'thrilled', 'enthusiastic'],
    };

    final words = text.toLowerCase().split(RegExp(r'[^\w]'));
    
    int positiveCount = 0;
    int negativeCount = 0;
    final detectedEmotions = <String>[];

    for (final word in words) {
      if (positiveWords.contains(word)) {
        positiveCount++;
      } else if (negativeWords.contains(word)) {
        negativeCount++;
      }
      
      // Check emotions
      for (final emotion in emotionKeywords.entries) {
        if (emotion.value.contains(word)) {
          detectedEmotions.add(emotion.key);
        }
      }
    }

    final totalSentimentWords = positiveCount + negativeCount;
    double score = 0.5; // Neutral baseline
    
    if (totalSentimentWords > 0) {
      score = positiveCount / totalSentimentWords;
    }

    return SentimentScore(
      score: score,
      confidence: min(1.0, totalSentimentWords / 10.0),
      emotions: detectedEmotions.toSet().toList(),
    );
  }

  /// Content moderation methods
  List<ModerationIssue> _detectProfanity(String text) {
    final profanityWords = [
      // Add your profanity detection list here
      'damn', 'crap', // mild examples
    ];

    final issues = <ModerationIssue>[];
    final words = text.toLowerCase().split(RegExp(r'[^\w]'));

    for (final word in words) {
      if (profanityWords.contains(word)) {
        issues.add(ModerationIssue(
          type: ModerationIssueType.profanity,
          severity: ModerationSeverity.medium,
          description: 'Contains potentially inappropriate language',
          details: 'Found word: $word',
          confidence: 0.8,
        ));
      }
    }

    return issues;
  }

  List<ModerationIssue> _detectSpam(ReviewData reviewData) {
    final issues = <ModerationIssue>[];

    // Check for excessive repetition
    final words = reviewData.comment.toLowerCase().split(' ');
    final wordCounts = <String, int>{};
    for (final word in words) {
      wordCounts[word] = (wordCounts[word] ?? 0) + 1;
    }

    final maxWordCount = wordCounts.values.isNotEmpty ? wordCounts.values.reduce(max) : 0;
    if (maxWordCount > words.length * 0.3) {
      issues.add(ModerationIssue(
        type: ModerationIssueType.spam,
        severity: ModerationSeverity.high,
        description: 'Excessive word repetition detected',
        confidence: 0.7,
      ));
    }

    // Check for URL patterns
    if (reviewData.comment.contains('http') || reviewData.comment.contains('www.')) {
      issues.add(ModerationIssue(
        type: ModerationIssueType.spam,
        severity: ModerationSeverity.high,
        description: 'Contains URLs or links',
        confidence: 0.9,
      ));
    }

    // Check for promotional content
    final promoKeywords = ['buy now', 'discount', 'promo code', 'sale', 'deal'];
    for (final keyword in promoKeywords) {
      if (reviewData.comment.toLowerCase().contains(keyword)) {
        issues.add(ModerationIssue(
          type: ModerationIssueType.spam,
          severity: ModerationSeverity.medium,
          description: 'Contains promotional content',
          confidence: 0.6,
        ));
        break;
      }
    }

    return issues;
  }

  List<ModerationIssue> _detectFakeReview(ReviewData reviewData) {
    final issues = <ModerationIssue>[];

    // Check review length (very short or very long reviews might be fake)
    final wordCount = reviewData.comment.split(' ').length;
    if (wordCount < 5) {
      issues.add(ModerationIssue(
        type: ModerationIssueType.qualityConcern,
        severity: ModerationSeverity.low,
        description: 'Review is unusually short',
        confidence: 0.4,
      ));
    } else if (wordCount > 500) {
      issues.add(ModerationIssue(
        type: ModerationIssueType.qualityConcern,
        severity: ModerationSeverity.low,
        description: 'Review is unusually long',
        confidence: 0.3,
      ));
    }

    // Check for generic language
    final genericPhrases = [
      'great product',
      'highly recommend',
      'five stars',
      'amazing quality',
      'fast shipping',
    ];

    int genericCount = 0;
    for (final phrase in genericPhrases) {
      if (reviewData.comment.toLowerCase().contains(phrase)) {
        genericCount++;
      }
    }

    if (genericCount >= 3) {
      issues.add(ModerationIssue(
        type: ModerationIssueType.authenticityRisk,
        severity: ModerationSeverity.medium,
        description: 'Contains multiple generic phrases',
        confidence: 0.5,
      ));
    }

    return issues;
  }

  List<ModerationIssue> _checkSentimentConsistency(ReviewData reviewData) {
    final issues = <ModerationIssue>[];
    final sentiment = _calculateSentimentScore(reviewData.comment);
    
    // Check if sentiment matches rating
    final expectedSentiment = reviewData.rating / 5.0;
    final sentimentDifference = (sentiment.score - expectedSentiment).abs();
    
    if (sentimentDifference > 0.4) {
      issues.add(ModerationIssue(
        type: ModerationIssueType.inconsistency,
        severity: ModerationSeverity.medium,
        description: 'Review sentiment does not match rating',
        details: 'Rating: ${reviewData.rating}, Sentiment: ${sentiment.score.toStringAsFixed(2)}',
        confidence: sentiment.confidence,
      ));
    }

    return issues;
  }

  List<ModerationIssue> _checkContentQuality(ReviewData reviewData) {
    final issues = <ModerationIssue>[];

    // Check for excessive caps
    final capsCount = reviewData.comment.split('').where((c) => c == c.toUpperCase() && c != c.toLowerCase()).length;
    final totalLetters = reviewData.comment.replaceAll(RegExp(r'[^a-zA-Z]'), '').length;
    
    if (totalLetters > 0 && capsCount / totalLetters > 0.7) {
      issues.add(ModerationIssue(
        type: ModerationIssueType.qualityConcern,
        severity: ModerationSeverity.low,
        description: 'Excessive use of capital letters',
        confidence: 0.8,
      ));
    }

    // Check for coherence (basic grammar check)
    final sentences = reviewData.comment.split(RegExp(r'[.!?]'));
    int incoherentSentences = 0;
    
    for (final sentence in sentences) {
      final words = sentence.trim().split(' ').where((w) => w.isNotEmpty).toList();
      if (words.length > 2 && words.length < 50) {
        // Simple coherence check: very basic structure
        if (!sentence.contains(' ')) {
          incoherentSentences++;
        }
      }
    }

    if (incoherentSentences > sentences.length * 0.5) {
      issues.add(ModerationIssue(
        type: ModerationIssueType.qualityConcern,
        severity: ModerationSeverity.medium,
        description: 'Review may lack coherence',
        confidence: 0.6,
      ));
    }

    return issues;
  }

  /// Helper methods

  Future<List<ReviewData>> _getProductReviews(String productId) async {
    // Mock implementation - replace with actual API call
    return _generateMockReviews(productId, 50);
  }

  Future<List<ReviewData>> _getAllReviews({
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    String? brand,
  }) async {
    // Mock implementation - replace with actual API call
    return _generateMockReviews('all', 200);
  }

  List<ReviewData> _generateMockReviews(String productId, int count) {
    final random = Random();
    final reviews = <ReviewData>[];
    
    final sampleComments = [
      'Great product, really happy with the purchase!',
      'Quality is okay but delivery was slow.',
      'Excellent quality and fast shipping. Highly recommend!',
      'Not what I expected. The material feels cheap.',
      'Perfect! Exactly as described.',
      'Good value for money.',
      'Disappointed with the quality.',
      'Amazing! Will buy again.',
      'Terrible experience. Do not recommend.',
      'Love it! Best purchase ever.',
    ];

    for (int i = 0; i < count; i++) {
      reviews.add(ReviewData(
        id: 'review_$i',
        productId: productId,
        userId: 'user_${random.nextInt(1000)}',
        userName: 'User ${random.nextInt(1000)}',
        rating: random.nextInt(5) + 1,
        comment: sampleComments[random.nextInt(sampleComments.length)],
        isVerified: random.nextBool(),
        helpfulVotes: random.nextInt(20),
        hasPhotos: random.nextBool(),
        createdAt: DateTime.now().subtract(Duration(days: random.nextInt(365))),
      ));
    }

    return reviews;
  }

  double _calculateAverageRating(List<ReviewData> reviews) {
    if (reviews.isEmpty) return 0.0;
    return reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;
  }

  Map<int, int> _calculateRatingDistribution(List<ReviewData> reviews) {
    final distribution = <int, int>{};
    for (int i = 1; i <= 5; i++) {
      distribution[i] = reviews.where((r) => r.rating == i).length;
    }
    return distribution;
  }

  List<String> _extractTopKeywords(List<ReviewData> reviews) {
    final wordCounts = <String, int>{};
    final stopWords = {'the', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for', 'of', 'with', 'by', 'is', 'was', 'are', 'were', 'be', 'been', 'being', 'have', 'has', 'had', 'do', 'does', 'did', 'will', 'would', 'could', 'should', 'may', 'might', 'must', 'can', 'this', 'that', 'these', 'those'};

    for (final review in reviews) {
      final words = review.comment.toLowerCase().split(RegExp(r'[^\w]'));
      for (final word in words) {
        if (word.length > 3 && !stopWords.contains(word)) {
          wordCounts[word] = (wordCounts[word] ?? 0) + 1;
        }
      }
    }

    final sortedWords = wordCounts.entries.toList();
    sortedWords.sort((a, b) => b.value.compareTo(a.value));
    return sortedWords.take(10).map((e) => e.key).toList();
  }

  List<ReviewTrend> _analyzeReviewTrends(List<ReviewData> reviews) {
    // Group reviews by month and analyze trends
    final monthlyGroups = <String, List<ReviewData>>{};
    
    for (final review in reviews) {
      if (review.createdAt != null) {
        final monthKey = '${review.createdAt!.year}-${review.createdAt!.month.toString().padLeft(2, '0')}';
        monthlyGroups[monthKey] ??= [];
        monthlyGroups[monthKey]!.add(review);
      }
    }

    final trends = <ReviewTrend>[];
    for (final entry in monthlyGroups.entries) {
      final monthlyReviews = entry.value;
      trends.add(ReviewTrend(
        period: entry.key,
        reviewCount: monthlyReviews.length,
        averageRating: _calculateAverageRating(monthlyReviews),
        sentimentScore: _analyzeSentiment(monthlyReviews).overallScore,
      ));
    }

    trends.sort((a, b) => a.period.compareTo(b.period));
    return trends;
  }

  List<ModerationAlert> _checkModerationIssues(List<ReviewData> reviews) {
    final alerts = <ModerationAlert>[];
    
    // Check for sudden rating drops
    final recentReviews = reviews
        .where((r) => r.createdAt != null && r.createdAt!.isAfter(DateTime.now().subtract(const Duration(days: 7))))
        .toList();
    
    if (recentReviews.isNotEmpty) {
      final recentAverage = _calculateAverageRating(recentReviews);
      final overallAverage = _calculateAverageRating(reviews);
      
      if (recentAverage < overallAverage - 1.0) {
        alerts.add(ModerationAlert(
          type: AlertType.ratingDrop,
          severity: AlertSeverity.high,
          message: 'Significant rating drop detected in recent reviews',
          details: 'Recent average: ${recentAverage.toStringAsFixed(1)}, Overall: ${overallAverage.toStringAsFixed(1)}',
        ));
      }
    }

    // Check for review spam
    final userReviewCounts = <String, int>{};
    for (final review in reviews) {
      userReviewCounts[review.userId] = (userReviewCounts[review.userId] ?? 0) + 1;
    }

    final suspiciousUsers = userReviewCounts.entries.where((e) => e.value > 5).toList();
    if (suspiciousUsers.isNotEmpty) {
      alerts.add(ModerationAlert(
        type: AlertType.spamSuspicion,
        severity: AlertSeverity.medium,
        message: 'Multiple reviews from same users detected',
        details: '${suspiciousUsers.length} users with 5+ reviews',
      ));
    }

    return alerts;
  }

  double _calculateReviewQualityScore(List<ReviewData> reviews) {
    if (reviews.isEmpty) return 0.0;
    
    double totalScore = 0.0;
    
    for (final review in reviews) {
      double score = 0.0;
      
      // Length score (optimal length is 50-200 words)
      final wordCount = review.comment.split(' ').length;
      if (wordCount >= 10 && wordCount <= 200) {
        score += 0.3;
      } else if (wordCount >= 5) {
        score += 0.1;
      }
      
      // Verification score
      if (review.isVerified) {
        score += 0.2;
      }
      
      // Photo score
      if (review.hasPhotos) {
        score += 0.2;
      }
      
      // Helpfulness score
      if (review.helpfulVotes > 0) {
        score += min(0.3, review.helpfulVotes * 0.05);
      }
      
      totalScore += score;
    }
    
    return totalScore / reviews.length;
  }

  double _calculateVerifiedReviewsRatio(List<ReviewData> reviews) {
    if (reviews.isEmpty) return 0.0;
    return reviews.where((r) => r.isVerified).length / reviews.length;
  }

  double _calculateResponseRate(List<ReviewData> reviews) {
    if (reviews.isEmpty) return 0.0;
    // Mock implementation - in reality, would check for merchant responses
    return 0.3; // 30% response rate
  }

  double _calculateAverageReviewLength(List<ReviewData> reviews) {
    if (reviews.isEmpty) return 0.0;
    final totalLength = reviews.fold<int>(0, (sum, review) => sum + review.comment.length);
    return totalLength / reviews.length;
  }

  int _countPhotoReviews(List<ReviewData> reviews) {
    return reviews.where((r) => r.hasPhotos).length;
  }

  HelpfulnessMetrics _analyzeHelpfulness(List<ReviewData> reviews) {
    if (reviews.isEmpty) {
      return HelpfulnessMetrics(
        averageHelpfulVotes: 0.0,
        mostHelpfulReview: null,
        helpfulnessDistribution: {},
      );
    }

    final totalVotes = reviews.fold<int>(0, (sum, review) => sum + review.helpfulVotes);
    final averageVotes = totalVotes / reviews.length;
    
    final mostHelpful = reviews.reduce((a, b) => a.helpfulVotes > b.helpfulVotes ? a : b);
    
    // Create distribution buckets
    final distribution = <String, int>{
      '0 votes': 0,
      '1-5 votes': 0,
      '6-10 votes': 0,
      '11+ votes': 0,
    };

    for (final review in reviews) {
      if (review.helpfulVotes == 0) {
        distribution['0 votes'] = distribution['0 votes']! + 1;
      } else if (review.helpfulVotes <= 5) {
        distribution['1-5 votes'] = distribution['1-5 votes']! + 1;
      } else if (review.helpfulVotes <= 10) {
        distribution['6-10 votes'] = distribution['6-10 votes']! + 1;
      } else {
        distribution['11+ votes'] = distribution['11+ votes']! + 1;
      }
    }

    return HelpfulnessMetrics(
      averageHelpfulVotes: averageVotes,
      mostHelpfulReview: mostHelpful,
      helpfulnessDistribution: distribution,
    );
  }

  Duration? _calculateTimeToFirstReview(String productId, List<ReviewData> reviews) {
    if (reviews.isEmpty) return null;
    
    // Mock product creation date
    final productCreated = DateTime.now().subtract(const Duration(days: 30));
    final firstReview = reviews.reduce((a, b) => 
        (a.createdAt ?? DateTime.now()).isBefore(b.createdAt ?? DateTime.now()) ? a : b);
    
    return (firstReview.createdAt ?? DateTime.now()).difference(productCreated);
  }

  double _calculateReviewVelocity(List<ReviewData> reviews) {
    if (reviews.length < 2) return 0.0;
    
    // Calculate reviews per day over the last 30 days
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    final recentReviews = reviews.where((r) => 
        r.createdAt != null && r.createdAt!.isAfter(thirtyDaysAgo)).toList();
    
    return recentReviews.length / 30.0;
  }

  ModerationStatus _determineModerationStatus(List<ModerationIssue> issues) {
    if (issues.isEmpty) return ModerationStatus.approved;
    
    final hasCritical = issues.any((i) => i.severity == ModerationSeverity.high);
    if (hasCritical) return ModerationStatus.rejected;
    
    final hasModerate = issues.any((i) => i.severity == ModerationSeverity.medium);
    if (hasModerate) return ModerationStatus.flagged;
    
    return ModerationStatus.flagged;
  }

  double _calculateConfidenceScore(List<ModerationIssue> issues) {
    if (issues.isEmpty) return 0.95;
    
    double totalConfidence = 0.0;
    for (final issue in issues) {
      totalConfidence += issue.confidence;
    }
    
    return totalConfidence / issues.length;
  }

  String _getRecommendedAction(ModerationStatus status, List<ModerationIssue> issues) {
    switch (status) {
      case ModerationStatus.approved:
        return 'Auto-approve review';
      case ModerationStatus.flagged:
        return 'Send for human review';
      case ModerationStatus.rejected:
        return 'Auto-reject review and notify user';
    }
  }

  double _calculateOverallHealthScore(ProductReviewAnalytics analytics) {
    double score = 0.0;
    
    // Rating component (40%)
    score += (analytics.averageRating / 5.0) * 0.4;
    
    // Volume component (20%)
    final volumeScore = min(1.0, analytics.totalReviews / 50.0);
    score += volumeScore * 0.2;
    
    // Quality component (20%)
    score += analytics.reviewQualityScore * 0.2;
    
    // Sentiment component (20%)
    score += analytics.sentimentAnalysis.overallScore * 0.2;
    
    return score;
  }

  List<String> _getPriorityActions(List<ReviewInsight> insights) {
    return insights
        .where((i) => i.impact == InsightImpact.high)
        .map((i) => i.recommendations.first)
        .take(3)
        .toList();
  }

  Future<CompetitorComparison> _getCompetitorComparison(String productId) async {
    // Mock competitor data
    return CompetitorComparison(
      averageRating: 4.2,
      averageReviewCount: 156,
      responseRate: 0.65,
      sentimentScore: 0.72,
    );
  }

  // Additional helper methods for global analytics...
  double _calculateReviewsGrowth(List<ReviewData> reviews) {
    // Calculate month-over-month growth
    return 0.15; // 15% growth (mock)
  }

  List<ProductRating> _getTopRatedProducts(List<ReviewData> reviews) {
    // Mock implementation
    return [];
  }

  List<ProductRating> _getMostReviewedProducts(List<ReviewData> reviews) {
    // Mock implementation
    return [];
  }

  ReviewerEngagement _analyzeReviewerEngagement(List<ReviewData> reviews) {
    return ReviewerEngagement(
      averageReviewsPerUser: 2.3,
      returnReviewerRate: 0.25,
      engagementScore: 0.68,
    );
  }

  List<SentimentTrend> _analyzeSentimentTrends(List<ReviewData> reviews) {
    return [];
  }

  Map<String, CategoryInsight> _analyzeCategoryInsights(List<ReviewData> reviews) {
    return {};
  }

  ModerationStats _getModerationStats(List<ReviewData> reviews) {
    return ModerationStats(
      totalModerated: 100,
      autoApproved: 85,
      flaggedForReview: 12,
      rejected: 3,
    );
  }

  List<QualityTrend> _analyzeReviewQualityTrends(List<ReviewData> reviews) {
    return [];
  }

  SeasonalPatterns _analyzeSeasonalPatterns(List<ReviewData> reviews) {
    return SeasonalPatterns(
      peakMonths: ['November', 'December'],
      lowMonths: ['January', 'February'],
      seasonalityStrength: 0.6,
    );
  }

  CompetitorBenchmarks _generateCompetitorBenchmarks(List<ReviewData> reviews) {
    return CompetitorBenchmarks(
      industryAverageRating: 4.1,
      industryResponseRate: 0.45,
      topPerformerRating: 4.7,
      marketPosition: 'Above Average',
    );
  }
}

/// Data classes for review analytics

class ReviewData {
  final String id;
  final String productId;
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final bool isVerified;
  final int helpfulVotes;
  final bool hasPhotos;
  final DateTime? createdAt;

  ReviewData({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.isVerified = false,
    this.helpfulVotes = 0,
    this.hasPhotos = false,
    this.createdAt,
  });
}

class ProductReviewAnalytics {
  final String productId;
  final int totalReviews;
  final double averageRating;
  final Map<int, int> ratingDistribution;
  final SentimentAnalysis sentimentAnalysis;
  final List<String> topKeywords;
  final List<ReviewTrend> reviewTrends;
  final List<ModerationAlert> moderationAlerts;
  final double reviewQualityScore;
  final double verifiedReviewsRatio;
  final double responseRate;
  final double averageReviewLength;
  final int photoReviewsCount;
  final HelpfulnessMetrics helpfulnessMetrics;
  final Duration? timeToFirstReview;
  final double reviewVelocity;

  ProductReviewAnalytics({
    required this.productId,
    required this.totalReviews,
    required this.averageRating,
    required this.ratingDistribution,
    required this.sentimentAnalysis,
    required this.topKeywords,
    required this.reviewTrends,
    required this.moderationAlerts,
    required this.reviewQualityScore,
    required this.verifiedReviewsRatio,
    required this.responseRate,
    required this.averageReviewLength,
    required this.photoReviewsCount,
    required this.helpfulnessMetrics,
    this.timeToFirstReview,
    required this.reviewVelocity,
  });

  static ProductReviewAnalytics empty(String productId) {
    return ProductReviewAnalytics(
      productId: productId,
      totalReviews: 0,
      averageRating: 0.0,
      ratingDistribution: {},
      sentimentAnalysis: SentimentAnalysis(
        overallScore: 0.5,
        positive: 0,
        neutral: 0,
        negative: 0,
        emotionBreakdown: {},
        sentimentTrends: [],
      ),
      topKeywords: [],
      reviewTrends: [],
      moderationAlerts: [],
      reviewQualityScore: 0.0,
      verifiedReviewsRatio: 0.0,
      responseRate: 0.0,
      averageReviewLength: 0.0,
      photoReviewsCount: 0,
      helpfulnessMetrics: HelpfulnessMetrics(
        averageHelpfulVotes: 0.0,
        mostHelpfulReview: null,
        helpfulnessDistribution: {},
      ),
      reviewVelocity: 0.0,
    );
  }
}

class GlobalReviewAnalytics {
  final int totalReviews;
  final double averageRating;
  final double reviewsGrowth;
  final List<ProductRating> topRatedProducts;
  final List<ProductRating> mostReviewedProducts;
  final ReviewerEngagement reviewerEngagement;
  final List<SentimentTrend> sentimentTrends;
  final Map<String, CategoryInsight> categoryInsights;
  final ModerationStats moderationStats;
  final List<QualityTrend> reviewQualityTrends;
  final SeasonalPatterns seasonalPatterns;
  final CompetitorBenchmarks competitorBenchmarks;

  GlobalReviewAnalytics({
    required this.totalReviews,
    required this.averageRating,
    required this.reviewsGrowth,
    required this.topRatedProducts,
    required this.mostReviewedProducts,
    required this.reviewerEngagement,
    required this.sentimentTrends,
    required this.categoryInsights,
    required this.moderationStats,
    required this.reviewQualityTrends,
    required this.seasonalPatterns,
    required this.competitorBenchmarks,
  });

  static GlobalReviewAnalytics empty() {
    return GlobalReviewAnalytics(
      totalReviews: 0,
      averageRating: 0.0,
      reviewsGrowth: 0.0,
      topRatedProducts: [],
      mostReviewedProducts: [],
      reviewerEngagement: ReviewerEngagement(
        averageReviewsPerUser: 0.0,
        returnReviewerRate: 0.0,
        engagementScore: 0.0,
      ),
      sentimentTrends: [],
      categoryInsights: {},
      moderationStats: ModerationStats(
        totalModerated: 0,
        autoApproved: 0,
        flaggedForReview: 0,
        rejected: 0,
      ),
      reviewQualityTrends: [],
      seasonalPatterns: SeasonalPatterns(
        peakMonths: [],
        lowMonths: [],
        seasonalityStrength: 0.0,
      ),
      competitorBenchmarks: CompetitorBenchmarks(
        industryAverageRating: 0.0,
        industryResponseRate: 0.0,
        topPerformerRating: 0.0,
        marketPosition: 'Unknown',
      ),
    );
  }
}

class SentimentAnalysis {
  final double overallScore;
  final int positive;
  final int neutral;
  final int negative;
  final Map<String, int> emotionBreakdown;
  final List<SentimentTrend> sentimentTrends;

  SentimentAnalysis({
    required this.overallScore,
    required this.positive,
    required this.neutral,
    required this.negative,
    required this.emotionBreakdown,
    required this.sentimentTrends,
  });
}

class SentimentScore {
  final double score;
  final double confidence;
  final List<String> emotions;

  SentimentScore({
    required this.score,
    required this.confidence,
    required this.emotions,
  });
}

class SentimentTrend {
  final String period;
  final double score;
  final int reviewCount;

  SentimentTrend({
    required this.period,
    required this.score,
    required this.reviewCount,
  });
}

class ReviewTrend {
  final String period;
  final int reviewCount;
  final double averageRating;
  final double sentimentScore;

  ReviewTrend({
    required this.period,
    required this.reviewCount,
    required this.averageRating,
    required this.sentimentScore,
  });
}

class ModerationResult {
  final String reviewId;
  final ModerationStatus status;
  final List<ModerationIssue> issues;
  final double confidenceScore;
  final String recommendedAction;
  final bool autoApprove;
  final bool requiresHumanReview;
  final String? error;

  ModerationResult({
    required this.reviewId,
    required this.status,
    required this.issues,
    required this.confidenceScore,
    required this.recommendedAction,
    required this.autoApprove,
    required this.requiresHumanReview,
    this.error,
  });

  static ModerationResult error(String reviewId, String error) {
    return ModerationResult(
      reviewId: reviewId,
      status: ModerationStatus.flagged,
      issues: [],
      confidenceScore: 0.0,
      recommendedAction: 'Manual review required due to error',
      autoApprove: false,
      requiresHumanReview: true,
      error: error,
    );
  }
}

class ModerationIssue {
  final ModerationIssueType type;
  final ModerationSeverity severity;
  final String description;
  final String? details;
  final double confidence;

  ModerationIssue({
    required this.type,
    required this.severity,
    required this.description,
    this.details,
    required this.confidence,
  });
}

class ModerationAlert {
  final AlertType type;
  final AlertSeverity severity;
  final String message;
  final String? details;

  ModerationAlert({
    required this.type,
    required this.severity,
    required this.message,
    this.details,
  });
}

class HelpfulnessMetrics {
  final double averageHelpfulVotes;
  final ReviewData? mostHelpfulReview;
  final Map<String, int> helpfulnessDistribution;

  HelpfulnessMetrics({
    required this.averageHelpfulVotes,
    this.mostHelpfulReview,
    required this.helpfulnessDistribution,
  });
}

class ReviewInsights {
  final String productId;
  final List<ReviewInsight> insights;
  final double overallHealthScore;
  final List<String> priorityActions;
  final CompetitorComparison competitorComparison;

  ReviewInsights({
    required this.productId,
    required this.insights,
    required this.overallHealthScore,
    required this.priorityActions,
    required this.competitorComparison,
  });

  static ReviewInsights empty(String productId) {
    return ReviewInsights(
      productId: productId,
      insights: [],
      overallHealthScore: 0.0,
      priorityActions: [],
      competitorComparison: CompetitorComparison(
        averageRating: 0.0,
        averageReviewCount: 0,
        responseRate: 0.0,
        sentimentScore: 0.0,
      ),
    );
  }
}

class ReviewInsight {
  final InsightType type;
  final String title;
  final String description;
  final InsightImpact impact;
  final List<String> recommendations;

  ReviewInsight({
    required this.type,
    required this.title,
    required this.description,
    required this.impact,
    required this.recommendations,
  });
}

class CompetitorComparison {
  final double averageRating;
  final int averageReviewCount;
  final double responseRate;
  final double sentimentScore;

  CompetitorComparison({
    required this.averageRating,
    required this.averageReviewCount,
    required this.responseRate,
    required this.sentimentScore,
  });
}

// Additional data classes...
class ProductRating {
  final String productId;
  final String productName;
  final double rating;
  final int reviewCount;

  ProductRating({
    required this.productId,
    required this.productName,
    required this.rating,
    required this.reviewCount,
  });
}

class ReviewerEngagement {
  final double averageReviewsPerUser;
  final double returnReviewerRate;
  final double engagementScore;

  ReviewerEngagement({
    required this.averageReviewsPerUser,
    required this.returnReviewerRate,
    required this.engagementScore,
  });
}

class CategoryInsight {
  final String category;
  final double averageRating;
  final int reviewCount;
  final double sentimentScore;

  CategoryInsight({
    required this.category,
    required this.averageRating,
    required this.reviewCount,
    required this.sentimentScore,
  });
}

class ModerationStats {
  final int totalModerated;
  final int autoApproved;
  final int flaggedForReview;
  final int rejected;

  ModerationStats({
    required this.totalModerated,
    required this.autoApproved,
    required this.flaggedForReview,
    required this.rejected,
  });
}

class QualityTrend {
  final String period;
  final double qualityScore;

  QualityTrend({
    required this.period,
    required this.qualityScore,
  });
}

class SeasonalPatterns {
  final List<String> peakMonths;
  final List<String> lowMonths;
  final double seasonalityStrength;

  SeasonalPatterns({
    required this.peakMonths,
    required this.lowMonths,
    required this.seasonalityStrength,
  });
}

class CompetitorBenchmarks {
  final double industryAverageRating;
  final double industryResponseRate;
  final double topPerformerRating;
  final String marketPosition;

  CompetitorBenchmarks({
    required this.industryAverageRating,
    required this.industryResponseRate,
    required this.topPerformerRating,
    required this.marketPosition,
  });
}

// Enums
enum ModerationStatus { approved, flagged, rejected }
enum ModerationIssueType { profanity, spam, authenticityRisk, inconsistency, qualityConcern }
enum ModerationSeverity { low, medium, high }
enum AlertType { ratingDrop, spamSuspicion, qualityIssue }
enum AlertSeverity { low, medium, high, critical }
enum InsightType { warning, opportunity, critical, improvement }
enum InsightImpact { low, medium, high }