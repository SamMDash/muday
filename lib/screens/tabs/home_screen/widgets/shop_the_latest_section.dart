import 'package:flutter/material.dart';
import 'package:zemen/screens/tabs/home_screen/widgets/fashion_product_card.dart';

class ShopTheLatestSection extends StatefulWidget {
  final List<Map<String, dynamic>> quickFilters;
  final Function(int) onFilterSelected;
  final List<Map<String, dynamic>> products;
  final VoidCallback onLoadMore;
  final bool isLoadingMore;

  const ShopTheLatestSection({
    Key? key,
    required this.quickFilters,
    required this.onFilterSelected,
    required this.products,
    required this.onLoadMore,
    required this.isLoadingMore,
  }) : super(key: key);

  @override
  _ShopTheLatestSectionState createState() => _ShopTheLatestSectionState();
}

class _ShopTheLatestSectionState extends State<ShopTheLatestSection> {
  bool _isQuickFilterSticky = false;

  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _quickFilters = [
    {'name': 'NEW IN', 'isSelected': true},
    {'name': 'SALE', 'isSelected': false},
    {'name': 'MATCHING SETS', 'isSelected': false},
    {'name': 'GRAPHICS', 'isSelected': false},
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final isSticky = _scrollController.offset > 0;
    if (isSticky != _isQuickFilterSticky) {
      setState(() {
        _isQuickFilterSticky = isSticky;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _quickFilters.map((filter) {
              final index = _quickFilters.indexOf(filter);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: ChoiceChip(
                  label: Text(
                    filter['name'],
                    style: TextStyle(color: filter['isSelected'] ? Colors.white : Colors.black),
                  ),
                  selected: filter['isSelected'],
                  selectedColor: Colors.blue,
                  onSelected: (_) {
                    setState(() {
                      for (var f in _quickFilters) {
                        f['isSelected'] = false;
                      }
                      _quickFilters[index]['isSelected'] = true;
                    });
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16.0),
        Stack(
          children: [
            SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  const SizedBox(height: 16.0),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: widget.quickFilters.map((filter) {
                        final index = widget.quickFilters.indexOf(filter);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: ChoiceChip(
                            label: Text(
                              filter['name'],
                              style: TextStyle(color: filter['isSelected'] ? Colors.white : Colors.black),
                            ),
                            selected: filter['isSelected'],
                            selectedColor: Colors.blue,
                            onSelected: (_) => widget.onFilterSelected(index),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isMobile ? 2 : 3,
                      crossAxisSpacing: 16.0,
                      mainAxisSpacing: 16.0,
                      childAspectRatio: 0.7,
                    ),
                    itemCount: widget.products.length,
                    itemBuilder: (context, index) {
                      final product = widget.products[index];
                      return FashionProductCard(
                        name: product['name'],
                        price: product['price'],
                        imageUrl: product['imageUrl'],
                        discount: product['discount'],
                        isNew: product['isNew'],
                        isWishlisted: product['isWishlisted'],
                        colors: product['colors'],
                        onTap: product['onTap'],
                        onFavorite: product['onFavorite'],
                        onAddToCart: product['onAddToCart'],
                      );
                    },
                  ),
                  const SizedBox(height: 16.0),
                  Center(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                      ),
                      onPressed: widget.isLoadingMore ? null : widget.onLoadMore,
                      child: widget.isLoadingMore
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "Load More",
                              style: TextStyle(color: Colors.white, fontSize: 16.0),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            if (_isQuickFilterSticky)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  color: Colors.white,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: widget.quickFilters.map((filter) {
                        final index = widget.quickFilters.indexOf(filter);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: ChoiceChip(
                            label: Text(
                              filter['name'],
                              style: TextStyle(color: filter['isSelected'] ? Colors.white : Colors.black),
                            ),
                            selected: filter['isSelected'],
                            selectedColor: Colors.blue,
                            onSelected: (_) => widget.onFilterSelected(index),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}