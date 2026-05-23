import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:zemen/core/utils/app_logger.dart';

final logger = AppLogger.getModuleLogger('S3ImageDebug');

/// Debug widget to test S3 image loading
class S3ImageDebugWidget extends StatefulWidget {
  const S3ImageDebugWidget({super.key});

  @override
  State<S3ImageDebugWidget> createState() => _S3ImageDebugWidgetState();
}

class _S3ImageDebugWidgetState extends State<S3ImageDebugWidget> {
  final List<String> testUrls = [
    'https://zemenbucket.s3.eu-north-1.amazonaws.com/products/6921a928-1770-408e-9f71-4504ac0dc09d.jpg',
    'https://zemenbucket.s3.eu-north-1.amazonaws.com/products/0f11169e-93da-42cc-babe-c0e862608a2b.jpg',
    'https://zemenbucket.s3.eu-north-1.amazonaws.com/products/8b0b9347-6a5f-4220-b422-5e148a8b2134.jpg',
    'https://images.pexels.com/photos/249558/pexels-photo-249558.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1', // Control - this should work
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('S3 Image Debug'),
        backgroundColor: Colors.black,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView.builder(
          itemCount: testUrls.length,
          itemBuilder: (context, index) {
            final url = testUrls[index];
            final isS3Url = url.contains('zemenbucket');

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isS3Url
                          ? 'S3 Image ${index + 1}'
                          : 'Control Image (Pexels)',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isS3Url ? Colors.blue : Colors.green,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(url, style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 16),

                    // Test with CachedNetworkImage
                    const Text(
                      'CachedNetworkImage:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        placeholder:
                            (context, url) => const Center(
                              child: CircularProgressIndicator(),
                            ),
                        errorWidget: (context, url, error) {
                          logger.e('CachedNetworkImage error for $url: $error');
                          return Container(
                            color: Colors.red.shade100,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error, color: Colors.red),
                                const SizedBox(height: 8),
                                Text(
                                  'CachedNetworkImage Error',
                                  style: TextStyle(color: Colors.red.shade700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  error.toString(),
                                  style: const TextStyle(fontSize: 10),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Test with Image.network
                    const Text(
                      'Image.network:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Image.network(
                        url,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          logger.e('Image.network error for $url: $error');
                          return Container(
                            color: Colors.orange.shade100,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error, color: Colors.orange),
                                const SizedBox(height: 8),
                                Text(
                                  'Image.network Error',
                                  style: TextStyle(
                                    color: Colors.orange.shade700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  error.toString(),
                                  style: const TextStyle(fontSize: 10),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
