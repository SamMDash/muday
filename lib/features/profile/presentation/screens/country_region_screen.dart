import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class CountryRegionScreen extends StatefulWidget {
  const CountryRegionScreen({super.key});

  @override
  State<CountryRegionScreen> createState() => _CountryRegionScreenState();
}

class _CountryRegionScreenState extends State<CountryRegionScreen> {
  String selectedCountry = 'European Union';
  String selectedCurrency = 'EUR €';
  final TextEditingController _searchController = TextEditingController();
  
  final List<Map<String, String>> countries = [
    {'name': 'European Union', 'currency': 'EUR €', 'flag': '🇪🇺'},
    {'name': 'United Arab Emirates', 'currency': 'AED د.إ', 'flag': '🇦🇪'},
    {'name': 'Albania', 'currency': 'ALL L', 'flag': '🇦🇱'},
    {'name': 'Angola', 'currency': 'AOA Kz', 'flag': '🇦🇴'},
    {'name': 'Australia', 'currency': 'AUD \$', 'flag': '🇦🇺'},
    {'name': 'Canada', 'currency': 'CAD \$', 'flag': '🇨🇦'},
    {'name': 'Switzerland', 'currency': 'CHF CHF', 'flag': '🇨🇭'},
    {'name': 'Chile', 'currency': 'CLP \$', 'flag': '🇨🇱'},
    {'name': 'Czech Republic', 'currency': 'CZK Kč', 'flag': '🇨🇿'},
    {'name': 'Denmark', 'currency': 'DKK kr.', 'flag': '🇩🇰'},
  ];

  List<Map<String, String>> filteredCountries = [];

  @override
  void initState() {
    super.initState();
    filteredCountries = countries;
    _searchController.addListener(_filterCountries);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterCountries() {
    setState(() {
      if (_searchController.text.isEmpty) {
        filteredCountries = countries;
      } else {
        filteredCountries = countries
            .where((country) =>
                country['name']!
                    .toLowerCase()
                    .contains(_searchController.text.toLowerCase()) ||
                country['currency']!
                    .toLowerCase()
                    .contains(_searchController.text.toLowerCase()))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back, color: Colors.black),
        ),
        title: const Text(
          'Country + Region',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => context.go('/cart'),
            icon: Stack(
              children: [
                const Icon(Icons.shopping_bag_outlined, color: Colors.black),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: const Text(
                      '2',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR CURRENCY AND REGION',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Current selection
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Text('🇪🇺', style: TextStyle(fontSize: 24)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          selectedCountry,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      Text(
                        '($selectedCurrency)',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your order will be billed in $selectedCurrency.',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 24),
                
                // Search field
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Search for currency or region',
                      hintStyle: TextStyle(color: Colors.grey),
                      border: InputBorder.none,
                      icon: Icon(Icons.search, color: Colors.grey),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Countries list
          Expanded(
            child: ListView(
              children: [
                // Recommended section
                if (_searchController.text.isEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      'Recommended based on your current location.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  _buildCountryTile(
                    flag: '🇪🇺',
                    name: 'European Union',
                    currency: 'EUR €',
                    isRecommended: true,
                  ),
                  const Divider(),
                ],
                
                // All countries
                ...filteredCountries.map((country) => _buildCountryTile(
                  flag: country['flag']!,
                  name: country['name']!,
                  currency: country['currency']!,
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountryTile({
    required String flag,
    required String name,
    required String currency,
    bool isRecommended = false,
  }) {
    final isSelected = name == selectedCountry;
    
    return InkWell(
      onTap: () {
        setState(() {
          selectedCountry = name;
          selectedCurrency = currency;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        color: isSelected ? Colors.blue.shade50 : Colors.white,
        child: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            Text(
              currency,
              style: TextStyle(
                fontSize: 14,
                color: isSelected ? Colors.blue : Colors.grey,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
