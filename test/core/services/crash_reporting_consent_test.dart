import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zemen/core/services/crash/crash_reporting_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('disabling crash reporting clears locally queued reports', () async {
    SharedPreferences.setMockInitialValues({
      'crash_reporting_enabled': true,
      'offline_crash_reports_queue': ['{"error":"queued"}'],
    });

    await CrashReportingService.setEnabled(false);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('crash_reporting_enabled'), isFalse);
    expect(prefs.containsKey('offline_crash_reports_queue'), isFalse);

    await CrashReportingService.setEnabled(true);
  });
}
