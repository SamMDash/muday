import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/screens/tabs/home_screen/widgets/fashion_product_card.dart';
import 'package:zemen/screens/tabs/home_screen/widgets/load_more_button.dart';
import 'package:zemen/providers/product_provider.dart';
import 'package:zemen/screens/tabs/home_screen/widgets/filter_navigation.dart.dart';

class ShopTheLatestSection extends ConsumerStatefulWidget {
  final List<Map<String, dynamic>> quickFilters;
  final Function(int) onFilterSelected;
  final VoidCallback onLoadMore;
  final bool isLoadingMore;

  const ShopTheLatestSection({
    Key? key,
    required this.quickFilters,
    required this.onFilterSelected,
    required this.onLoadMore,
    required this.isLoadingMore,
  }) : super(key: key);

  @override
  _ShopTheLatestSectionState createState() => _ShopTheLatestSectionState();
}

class _ShopTheLatestSectionState extends ConsumerState<ShopTheLatestSection> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).fetchProducts();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productState = ref.watch(productProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 16.0 : 24.0,
            vertical: isMobile ? 8.0 : 12.0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Shop the Latest",
                style: TextStyle(
                  fontSize: isMobile ? 20.0 : 28.0,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: Text(
                  "See All",
                  style: TextStyle(
                    fontSize: isMobile ? 14.0 : 16.0,
                    decoration: TextDecoration.underline,
                    color: Colors.blue,
                  ),
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: QuickFilters(
            filters: widget.quickFilters,
            onFilterSelected: widget.onFilterSelected,
          ),
        ),
        const SizedBox(height: 16.0),
        SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            children: [
              const SizedBox(height: 16.0),
              productState.isLoading
                  ? Center(child: CircularProgressIndicator())
                  : GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: isMobile ? 2 : 3,
                        crossAxisSpacing: 16.0,
                        mainAxisSpacing: 16.0,
                        childAspectRatio: 0.7,
                      ),
                      itemCount: productState.products.length,
                      itemBuilder: (context, index) {
                        final product = productState.products[index];
                        return FashionProductCard(
                          name: product.name,
                          price: product.price,
                          imageUrl: product.images.isNotEmpty ? product.images[0] : '',
                          discount: product.discount ?? 0,
                          isNew: product.isNew,
                          isWishlisted: false, // Update with wishlist logic if needed
                          colors: product.color,
                          onTap: () {},
                          onFavorite: () {},
                          onAddToCart: () {},
                        );
                      },
                    ),
              const SizedBox(height: 16.0),
              Center(
                child: LoadMoreButton(
                  isLoading: widget.isLoadingMore,
                  onPressed: widget.onLoadMore,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}