import 'dart:convert';
import 'dart:io';
import 'package:zemen/app/config/config.dart';

Future<void> main() async {
  final client = HttpClient();
  final categories = ['HABESHA KEMIS', 'CHIFFON', 'LEATHER', 'JEWELLERY'];

  for (final category in categories) {
    try {
      final request = await client.getUrl(
        Uri.parse(
          '${ApiConfig.apiUrl}/sellers/category/${Uri.encodeComponent(category)}',
        ),
      );
      request.headers.set('Accept', 'application/json');

      final response = await request.close();
      if (response.statusCode == 200) {
        final responseBody = await response.transform(utf8.decoder).join();
        final data = json.decode(responseBody);
        stdout.writeln('$category: ${data['count']} sellers');
      } else {
        stdout.writeln('$category: Error ${response.statusCode}');
      }
    } catch (e) {
      stdout.writeln('$category: Exception $e');
    }
  }

  client.close();
}
