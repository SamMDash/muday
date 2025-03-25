import 'package:flutter/material.dart';

class SearchWidget extends StatefulWidget {
  final VoidCallback onClose;
  final List<String> suggestions;
  final List<Map<String, dynamic>> products;

  const SearchWidget({
    required this.onClose,
    required this.suggestions,
    required this.products,
    Key? key,
  }) : super(key: key);

  @override
  _SearchWidgetState createState() => _SearchWidgetState();
}

class _SearchWidgetState extends State<SearchWidget> {
  String activeTab = 'Women';

  Widget renderContent() {
    switch (activeTab) {
      case 'Women':
        return Center(child: Text('Women Tab Content'));
      case 'Men':
        return Center(child: Text('Men Tab Content'));
      case 'Kids':
        return Center(child: Text('Kids Tab Content'));
      case 'Beauty':
        return Center(child: Text('Beauty Tab Content'));
      default:
        return Container();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['Women', 'Men', 'Kids', 'Beauty'].map((tab) {
              final isActive = activeTab == tab;
              return GestureDetector(
                onTap: () => setState(() => activeTab = tab),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        tab,
                        style: TextStyle(
                          color: isActive
                              ? Theme.of(context).primaryColor
                              : Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                      ),
                    ),
                    if (isActive)
                      Container(
                        height: 2,
                        width: 50,
                        color: Theme.of(context).primaryColor,
                      ),
                  ],
                ),
              );
            }).toList(),
          ),
          Expanded(child: renderContent()),
        ],
      ),
    );
  }
}