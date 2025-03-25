import 'package:flutter/material.dart';

class ListDisplay<T> extends StatelessWidget {
  final List<T> items;
  final String emptyMessage;
  final Widget Function(BuildContext, T) itemBuilder;

  const ListDisplay({
    Key? key,
    required this.items,
    required this.emptyMessage,
    required this.itemBuilder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          emptyMessage,
          style: const TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
        ),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 200),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        itemBuilder: (context, index) => itemBuilder(context, items[index]),
      ),
    );
  }
}