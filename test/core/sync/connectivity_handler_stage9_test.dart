import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zemen/core/sync/connectivity_handler.dart';

void main() {
  group('mapConnectivityResults', () {
    test('detects Wi-Fi even when none is the first reported interface', () {
      expect(
        mapConnectivityResults([
          ConnectivityResult.none,
          ConnectivityResult.wifi,
        ]),
        ConnectivityStatus.online,
      );
    });

    test('detects mobile data when another interface is reported first', () {
      expect(
        mapConnectivityResults([
          ConnectivityResult.bluetooth,
          ConnectivityResult.mobile,
        ]),
        ConnectivityStatus.online,
      );
    });

    test('detects online state when Wi-Fi is followed by none', () {
      expect(
        mapConnectivityResults([
          ConnectivityResult.wifi,
          ConnectivityResult.none,
        ]),
        ConnectivityStatus.online,
      );
    });

    test('returns offline when no network interface is available', () {
      expect(
        mapConnectivityResults([ConnectivityResult.none]),
        ConnectivityStatus.offline,
      );
      expect(mapConnectivityResults([]), ConnectivityStatus.offline);
    });

    test('does not treat non-internet interfaces as internet connectivity', () {
      expect(
        mapConnectivityResults([ConnectivityResult.bluetooth]),
        ConnectivityStatus.unknown,
      );
      expect(
        mapConnectivityResults([ConnectivityResult.other]),
        ConnectivityStatus.unknown,
      );
    });
  });
}
