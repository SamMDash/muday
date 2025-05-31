import 'package:flutter/material.dart';

class PushNotificationsScreen extends StatelessWidget {
  const PushNotificationsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Push Notifications'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const ListTile(
            title: Text('Allow Push Notifications'),
            subtitle: Text("You're opted-in!"),
            trailing: Icon(Icons.check, color: Colors.green),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text('Pause all'),
            subtitle: const Text('Your notifications have been paused'),
            value: false,
            onChanged: (value) {},
          ),
          const Divider(),
          const ListTile(
            title: Text('What Notifications You Are Receiving'),
          ),
          const ListTile(
            leading: Icon(Icons.local_offer),
            title: Text('Exclusive App Deals'),
          ),
          const ListTile(
            leading: Icon(Icons.person),
            title: Text('Restocks Notifications'),
          ),
          const ListTile(
            leading: Icon(Icons.lock),
            title: Text('Item Running Low Alerts'),
          ),
        ],
      ),
    );
  }
}
