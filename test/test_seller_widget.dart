import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/shared/providers/navigation_providers.dart';
import 'package:zemen/shared/services/seller_service.dart';
import 'package:zemen/shared/services/logger_service.dart';

void main() {
  runApp(ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'Seller Test', home: SellerTestScreen());
  }
}

class SellerTestScreen extends ConsumerWidget {
  const SellerTestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellersAsync = ref.watch(topSellersProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Seller Test'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              // Clear cache and refresh
              SellerService.clearCache();
              ref.invalidate(topSellersProvider);
            },
          ),
        ],
      ),
      body: sellersAsync.when(
        loading: () => Center(child: CircularProgressIndicator()),
        error:
            (error, stack) => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Error: $error'),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      SellerService.clearCache();
                      ref.invalidate(topSellersProvider);
                    },
                    child: Text('Retry'),
                  ),
                ],
              ),
            ),
        data:
            (sellers) =>
                sellers.isEmpty
                    ? Center(child: Text('No sellers found'))
                    : ListView.builder(
                      itemCount: sellers.length,
                      itemBuilder: (context, index) {
                        final seller = sellers[index];
                        return ListTile(
                          title: Text(seller.businessName),
                          subtitle: Text(seller.name),
                          trailing: Text('Rating: ${seller.rating}'),
                        );
                      },
                    ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          LoggerService.logInfo('Testing direct API call...');
          try {
            final sellers = await SellerService.getTopSellers(limit: 6);
            LoggerService.logInfo(
              'Direct call result: ${sellers.length} sellers',
            );
            for (var seller in sellers) {
              LoggerService.logInfo('- ${seller.businessName}');
            }
          } catch (e, stack) {
            LoggerService.logError(
              'Direct call error',
              error: e,
              stackTrace: stack,
            );
          }
        },
        child: Icon(Icons.api),
      ),
    );
  }
}
