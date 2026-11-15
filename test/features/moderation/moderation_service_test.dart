import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/features/moderation/data/models/report_model.dart';
import 'package:zemen/features/moderation/services/moderation_service.dart';
import '../../helpers/mock_supabase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeTestSupabase();
  });

  group('ContentReport Model Tests', () {
    test('Correctly serializes product report to JSON', () {
      final report = ContentReport(
        reporterId: 'user-123',
        targetId: 'prod-456',
        contentType: ReportContentType.product,
        reason: ReportReason.inappropriateContent,
        details: 'Offensive product image',
      );

      final json = report.toJson();

      expect(json['reporter_id'], equals('user-123'));
      expect(json['target_id'], equals('prod-456'));
      expect(json['content_type'], equals('product'));
      expect(json['reason'], equals('inappropriateContent'));
      expect(json['reason_display'], equals('Inappropriate or Obscene Content'));
      expect(json['details'], equals('Offensive product image'));
      expect(json['status'], equals('pending_review'));
    });

    test('ReportReason display names are human-readable', () {
      expect(
        ReportReason.harassmentOrAbuse.displayName,
        equals('Harassment, Bullying, or Threats'),
      );
      expect(
        ReportReason.counterfeitOrMisleading.displayName,
        equals('Counterfeit or Misleading Item'),
      );
      expect(
        ReportReason.spamOrScam.displayName,
        equals('Spam, Fraud, or Scam'),
      );
    });
  });

  group('ModerationService User Blocking Tests', () {
    late ModerationService service;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      service = ModerationService();
    });

    test('Blocks and unblocks users in local storage', () async {
      expect(await service.isUserBlocked('seller-abc'), isFalse);

      await service.blockUser('seller-abc');
      expect(await service.isUserBlocked('seller-abc'), isTrue);

      final blockedSet = await service.getBlockedUserIds();
      expect(blockedSet.contains('seller-abc'), isTrue);

      await service.unblockUser('seller-abc');
      expect(await service.isUserBlocked('seller-abc'), isFalse);
    });
  });
}

