import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _screenshotProtectionChannel = MethodChannel('com.muday/security');
const _screenshotProtectionKey = 'screenshot_protection_enabled';

class ScreenshotProtectionState {
  final bool enabled;
  final bool isLoading;
  final bool isSaving;
  final String? error;

  const ScreenshotProtectionState({
    this.enabled = true,
    this.isLoading = true,
    this.isSaving = false,
    this.error,
  });

  ScreenshotProtectionState copyWith({
    bool? enabled,
    bool? isLoading,
    bool? isSaving,
    String? error,
    bool clearError = false,
  }) {
    return ScreenshotProtectionState(
      enabled: enabled ?? this.enabled,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final screenshotProtectionProvider = StateNotifierProvider<
    ScreenshotProtectionNotifier, ScreenshotProtectionState>(
  (ref) => ScreenshotProtectionNotifier(),
);

class ScreenshotProtectionNotifier
    extends StateNotifier<ScreenshotProtectionState> {
  ScreenshotProtectionNotifier() : super(const ScreenshotProtectionState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final row = await Supabase.instance.client
          .from('app_settings')
          .select('value')
          .eq('key', _screenshotProtectionKey)
          .maybeSingle();
      final enabled = row == null ? true : row['value'] == true;
      state = state.copyWith(
        enabled: enabled,
        isLoading: false,
        isSaving: false,
        clearError: true,
      );
      await _applyToCurrentPlatform(enabled);
    } catch (error) {
      // Fail closed: retain protection if the remote policy cannot be read.
      state = state.copyWith(isLoading: false, error: error.toString());
      await _applyToCurrentPlatform(state.enabled);
    }
  }

  Future<void> setEnabled(bool enabled) async {
    if (state.isSaving) return;
    final previous = state.enabled;
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) {
        throw StateError('An authenticated administrator is required.');
      }

      final updated = await client
          .from('app_settings')
          .update({
            'value': enabled,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
            'updated_by': user.id,
          })
          .eq('key', _screenshotProtectionKey)
          .select('key')
          .maybeSingle();

      if (updated == null) {
        throw StateError('The setting was not updated. Check administrator access.');
      }

      state = state.copyWith(
        enabled: enabled,
        isSaving: false,
        clearError: true,
      );
      await _applyToCurrentPlatform(enabled);
    } catch (error) {
      state = state.copyWith(
        enabled: previous,
        isSaving: false,
        error: error.toString(),
      );
      await _applyToCurrentPlatform(previous);
    }
  }

  Future<void> _applyToCurrentPlatform(bool enabled) async {
    if (kIsWeb) return;
    try {
      await _screenshotProtectionChannel.invokeMethod<void>(
        'setScreenshotProtection',
        {'enabled': enabled},
      );
    } on MissingPluginException {
      // iOS does not provide an API to prevent screenshots. Android implements
      // FLAG_SECURE through MainActivity.
    } on PlatformException {
      // Keep the remote policy and UI state intact if a platform is unsupported.
    }
  }
}
