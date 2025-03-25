import 'package:flutter/material.dart';
import 'beauty_tab.dart';
import 'curve_tab.dart';
import 'kids_tab.dart';
import 'men_tab.dart';
import 'women_tab.dart';

class TopTabNavigator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Top Tabs'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Women'),
              Tab(text: 'Men'),
              Tab(text: 'Kids'),
              Tab(text: 'Beauty'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            WomenTab(),
            MenTab(),
            KidsTab(),
            BeautyTab(),
          ],
        ),
      ),
    );
  }
}