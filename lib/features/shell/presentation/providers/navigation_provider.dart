import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State class for navigation
class NavigationState {
  final int selectedTabIndex;

  const NavigationState({this.selectedTabIndex = 0});

  NavigationState copyWith({int? selectedTabIndex}) {
    return NavigationState(
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
    );
  }
}

/// Navigation state notifier to handle tab changes
class NavigationStateNotifier extends StateNotifier<NavigationState> {
  NavigationStateNotifier() : super(const NavigationState());

  /// Change the selected tab
  void setSelectedTab(int index) {
    state = state.copyWith(selectedTabIndex: index);
  }
}

/// Provider for navigation state
final navigationStateProvider =
    StateNotifierProvider<NavigationStateNotifier, NavigationState>((ref) {
      return NavigationStateNotifier();
    });
