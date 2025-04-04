import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:zemen/models/product.dart';
import 'package:zemen/services/products/product_service.dart';
import 'package:zemen/services/authentication/auth_service.dart';

class ProductDetailScreen extends StatelessWidget {
  final String productId;
  final ProductService _productService = ProductService();
  final AuthService _authService = AuthService();

  ProductDetailScreen({super.key, required this.productId});

  Future<Product> _fetchProductDetails() async {
    return await _productService.fetchProductById(productId);
  }

  void _postReview(BuildContext context, String reviewText, int rating) async {
    final isLoggedIn = _authService.isAuth;
    if (!isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You need to log in to post a review.')),
      );
      return;
    }

    try {
      await _productService.postReview(productId, reviewText, rating);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review posted successfully!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to post review: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLoggedIn = _authService.isAuth;

    return Scaffold(

      appBar: AppBar(
        title: Text('Product Details Is Logged In: $isLoggedIn'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {/* Add share functionality */},
          ),
        ],
      ),
      body: FutureBuilder<Product>(
        future: _fetchProductDetails(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildShimmerLoader();
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData) {
            return const Center(child: Text('Product not found'));
          }

          final product = snapshot.data!;
          return Stack(
            children: [
              SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageCarousel(product),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildProductHeader(product, theme),
                          const SizedBox(height: 16),
                          _buildPriceSection(product, theme),
                          const SizedBox(height: 24),
                          _buildActionButtons(context, colorScheme),
                          const SizedBox(height: 24),
                          _buildSectionTitle('Description', theme),
                          Text(
                            product.description,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 24),
                          _buildSpecifications(product, theme),
                          const SizedBox(height: 24),
                          _buildReviewsSection(product, theme),
                          const SizedBox(height: 24),
                          _buildReviewFormSection(theme),
                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _buildBottomActionBar(context, colorScheme),
            ],
          );
        },
      ),
    );
  }

  Widget _buildImageCarousel(Product product) {
    return CarouselSlider.builder(
      itemCount: product.images.length,
      options: CarouselOptions(
        autoPlay: true,
        aspectRatio: 1,
        viewportFraction: 1,
        enlargeCenterPage: true,
      ),
      itemBuilder: (context, index, realIndex) {
        return Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            image: DecorationImage(
              image: NetworkImage(product.images[index]),
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }

  Widget _buildProductHeader(Product product, ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    '${product.rating} (${product.reviewsCount} reviews)',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
          ),
        ),
        Chip(
          label: Text('${product.stock} in stock'),
          backgroundColor: product.stock > 5 
              ? Colors.green.shade100 
              : Colors.orange.shade100,
          labelStyle: TextStyle(
            color: product.stock > 5 ? Colors.green : Colors.orange,
          ),
        ),
      ],
    );
  }

  Widget _buildPriceSection(Product product, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Price:',
            style: theme.textTheme.titleMedium,
          ),
          Text(
            '\$${product.price.toStringAsFixed(2)}',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, ColorScheme colorScheme) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: const Icon(Icons.shopping_cart),
            label: const Text('Add to Cart'),
            onPressed: () {},
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.secondary,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: const Icon(Icons.credit_card),
            label: const Text('Buy Now'),
            onPressed: () {},
          ),
        ),
      ],
    );
  }

  Widget _buildSpecifications(Product product, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Specifications', theme),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: product.specifications.length,
          itemBuilder: (context, index) {
            return Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                product.specifications[index],
                style: theme.textTheme.bodyMedium,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildReviewsSection(Product product, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Customer Reviews (${product.reviewsCount})', theme),
        const SizedBox(height: 12),
        ...product.reviews.map((review) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      child: Text(review.userName[0]),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(review.userName),
                        Text(
                          '2 days ago',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(
                    5,
                    (index) => Icon(
                      index < review.rating 
                          ? Icons.star 
                          : Icons.star_border,
                      color: Colors.amber,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(review.comment),
              ],
            ),
          ),
        )),
      ],
    );
  }

  Widget _buildReviewFormSection(ThemeData theme) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Write a Review', theme),
            const SizedBox(height: 16),
            ReviewForm(onSubmit: (context, reviewText, rating) {
              _postReview(context, reviewText, rating);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildBottomActionBar(BuildContext context, ColorScheme colorScheme) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          boxShadow: [
            const BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.favorite_border),
                onPressed: () {},
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Add to Cart'),
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerLoader() {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          height: 100,
        );
      },
    );
  }
}

class ReviewForm extends StatefulWidget {
  final void Function(BuildContext context, String reviewText, int rating) onSubmit;

  const ReviewForm({super.key, required this.onSubmit});

  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  final _formKey = GlobalKey<FormState>();
  final _reviewController = TextEditingController();
  int _rating = 1;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            controller: _reviewController,
            decoration: const InputDecoration(labelText: 'Your Review'),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Please enter your review';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(5, (index) => GestureDetector(
              onTap: () {
                setState(() {
                  _rating = index + 1;
                });
              },
              child: Icon(
                index < _rating ? Icons.star : Icons.star_border,
                color: Colors.amber,
                size: 32,
              ),
            )),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              if (_formKey.currentState?.validate() ?? false) {
                widget.onSubmit(context, _reviewController.text, _rating);
                _reviewController.clear();
                setState(() {
                  _rating = 1;
                });
              }
            },
            child: const Text('Submit Review'),
          ),
        ],
      ),
    );
  }
}