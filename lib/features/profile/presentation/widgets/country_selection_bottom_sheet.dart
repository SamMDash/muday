import 'package:flutter/material.dart';

class CountrySelectionBottomSheet extends StatefulWidget {
  final ValueChanged<String> onCountrySelected;

  const CountrySelectionBottomSheet({
    super.key,
    required this.onCountrySelected,
  });

  @override
  CountrySelectionBottomSheetState createState() =>
      CountrySelectionBottomSheetState();
}

class CountrySelectionBottomSheetState
    extends State<CountrySelectionBottomSheet> {
  final List<String> _countries = [
    'Afghanistan',
    'Åland Islands',
    'Albania',
    'Algeria',
    'Andorra',
    'Angola',
    'Anguilla',
    'Antigua & Barbuda',
    'Argentina',
    // Add more countries as needed
  ];

  List<String> _filteredCountries = [];

  @override
  void initState() {
    super.initState();
    _filteredCountries = _countries;
  }

  void _filterCountries(String query) {
    setState(() {
      _filteredCountries =
          _countries
              .where(
                (country) =>
                    country.toLowerCase().contains(query.toLowerCase()),
              )
              .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: MediaQuery.of(context).viewInsets,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              onChanged: _filterCountries,
              decoration: InputDecoration(
                hintText: 'Search for currency or region',
                prefixIcon: const Icon(Icons.search),
                border: InputBorder.none, // Removed border
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            // Ensures the list is scrollable
            child: ListView.builder(
              itemCount: _filteredCountries.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(_filteredCountries[index]),
                  onTap:
                      () => widget.onCountrySelected(_filteredCountries[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
