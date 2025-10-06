import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  print('Testing Seller API directly...');

  final client = HttpClient();
  try {
    // Test the Azure API directly
    final request = await client.getUrl(
      Uri.parse(
        'https://zemen-axguc0ckc7fvbyga.eastus-01.azurewebsites.net/api/v1/sellers/category/HABESHA%20KEMIS',
      ),
    );
    request.headers.set('Accept', 'application/json');

    final response = await request.close();
    print('Response status: ${response.statusCode}');

    if (response.statusCode == 200) {
      final responseBody = await response.transform(utf8.decoder).join();
      final data = json.decode(responseBody);

      print('Response success: ${data['success']}');
      print('Sellers count: ${data['count']}');
      print('Category: ${data['category']}');

      if (data['sellers'] is List) {
        final sellers = data['sellers'] as List;
        print('Seller names:');
        for (var seller in sellers) {
          print('- ${seller['businessName']} (${seller['name']})');
        }
      }
    } else {
      print('Error: ${response.statusCode}');
      final errorBody = await response.transform(utf8.decoder).join();
      print('Error body: $errorBody');
    }
  } catch (e) {
    print('Exception: $e');
  } finally {
    client.close();
  }
}
