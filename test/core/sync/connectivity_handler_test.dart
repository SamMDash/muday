import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';

void main() {
  group('mapConnectivityResults', () {
    test('recognizes an online interface even when none is listed first', () {
      expect(
        mapConnectivityResults([
          ConnectivityResult.none,
          ConnectivityResult.wifi,
        ]),
        ConnectivityStatus.online,
      );
    });

    test('recognizes mobile data among multiple interfaces', () {
      expect(
        mapConnectivityResults([
          ConnectivityResult.bluetooth,
          ConnectivityResult.mobile,
        ]),
        ConnectivityStatus.online,
      );
    });

    test('reports offline when no interfaces are available', () {
      expect(
        mapConnectivityResults([ConnectivityResult.none]),
        ConnectivityStatus.offline,
      );
      expect(mapConnectivityResults([]), ConnectivityStatus.offline);
    });

    test('keeps non-network interfaces as unknown', () {
      expect(
        mapConnectivityResults([ConnectivityResult.bluetooth]),
        ConnectivityStatus.unknown,
      );
    });
  });
}
