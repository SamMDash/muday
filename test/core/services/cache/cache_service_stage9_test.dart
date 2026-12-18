import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/services/cache/cache_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheService.clearAll();
  });

  test('memory cache respects the configured entry expiration', () async {
    final stored = await CacheService.set(
      'short-lived-product-cache',
      'cached value',
      options: const CacheOptions(
        expiration: Duration(milliseconds: 5),
      ),
    );
    expect(stored, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 30));

    final value = await CacheService.get<String>('short-lived-product-cache');
    expect(value, isNull);
  });

  test('clearAll removes cache envelopes without clearing app preferences', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('app_locale', 'am_ET');
    await preferences.setBool('crash_reporting_enabled', false);
    await preferences.setInt('onboarding_version', 3);
    await preferences.setStringList('recent_searches', ['tibeb', 'coffee']);

    await CacheService.set('catalogue-cache:featured', <String>['item-1']);

    expect(await CacheService.clearAll(), isTrue);

    final refreshed = await SharedPreferences.getInstance();
    expect(refreshed.getString('app_locale'), 'am_ET');
    expect(refreshed.getBool('crash_reporting_enabled'), isFalse);
    expect(refreshed.getInt('onboarding_version'), 3);
    expect(refreshed.getStringList('recent_searches'), ['tibeb', 'coffee']);
    expect(refreshed.getString('catalogue-cache:featured'), isNull);
  });

  test('ignoreExpiration can still read an expired persistent entry', () async {
    await CacheService.set(
      'legacy-cache-entry',
      'retained value',
      options: const CacheOptions(
        expiration: Duration(milliseconds: 5),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));

    final value = await CacheService.get<String>(
      'legacy-cache-entry',
      options: const CacheRetrievalOptions(ignoreExpiration: true),
    );

    expect(value, 'retained value');
  });
}
