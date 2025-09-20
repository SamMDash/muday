import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/features/home/presentation/widgets/sections/shop_the_latest_section.dart';

void main() {
  testWidgets('Sticky filter appears when notifier toggles', (
    WidgetTester tester,
  ) async {
    final notifier = ValueNotifier<bool>(false);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ShopTheLatestSection(
              quickFilters: [
                {'name': 'All'},
                {'name': 'New'},
              ],
              onFilterSelected: (_) {},
              onLoadMore: () {},
              isLoadingMore: false,
              isFilterStickyNotifier: notifier,
            ),
          ),
        ),
      ),
    );

    // Initially sticky filter should be hidden
    expect(find.byKey(const ValueKey('sticky_filter_hidden')), findsOneWidget);

    // Toggle notifier
    notifier.value = true;
    await tester.pumpAndSettle();

    // Now sticky filter should be visible
    expect(find.byKey(const ValueKey('sticky_filter_visible')), findsOneWidget);
  });
}
