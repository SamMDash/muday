import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zemen/core/config/logger_config.dart';

/// Quick Logger Control Widget
/// Add this to your app to quickly toggle logging on/off
class LoggerControlWidget extends ConsumerWidget {
  const LoggerControlWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Logger Configuration',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text('Quick Actions:'),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton(
                  onPressed: () {
                    // Disable all verbose logging
                    LoggerConfig.moduleSettings.updateAll(
                      (key, value) => false,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('All verbose logging disabled'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                  child: const Text('Disable All'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    // Enable only error logging
                    LoggerConfig.moduleSettings.updateAll(
                      (key, value) => false,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Only errors will be shown'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  },
                  child: const Text('Errors Only'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Module Settings:'),
            const SizedBox(height: 8),
            ...LoggerConfig.moduleSettings.entries.map((entry) {
              return CheckboxListTile(
                title: Text(entry.key),
                value: entry.value,
                onChanged: (bool? value) {
                  LoggerConfig.moduleSettings[entry.key] = value ?? false;
                },
                dense: true,
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}
