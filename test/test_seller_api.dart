import 'dart:convert';
import 'dart:io';
import 'package:zemen/app/config/config.dart';

Future<void> main() async {
  stdout.writeln('Testing Seller API directly...');
  stdout.writeln('Using API URL: ${ApiConfig.apiUrl}');

  final client = HttpClient();
  try {
    // Test the Azure API directly
    final request = await client.getUrl(
      Uri.parse('${ApiConfig.apiUrl}/sellers/category/HABESHA%20KEMIS'),
    );
    request.headers.set('Accept', 'application/json');

    final response = await request.close();
    stdout.writeln('Response status: ${response.statusCode}');

    if (response.statusCode == 200) {
      final responseBody = await response.transform(utf8.decoder).join();
      final data = json.decode(responseBody);

      stdout.writeln('Response success: ${data['success']}');
      stdout.writeln('Sellers count: ${data['count']}');
      stdout.writeln('Category: ${data['category']}');

      if (data['sellers'] is List) {
        final sellers = data['sellers'] as List;
        stdout.writeln('Seller names:');
        for (var seller in sellers) {
          stdout.writeln('- ${seller['businessName']} (${seller['name']})');
        }
      }
    } else {
      stderr.writeln('Error: ${response.statusCode}');
      final errorBody = await response.transform(utf8.decoder).join();
      stderr.writeln('Error body: $errorBody');
    }
  } catch (e) {
    stderr.writeln('Exception: $e');
  } finally {
    client.close();
  }
}
