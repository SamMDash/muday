import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart' show getApplicationDocumentsDirectory;
import 'package:zemen/features/products/data/models/local_product.dart';
import 'package:zemen/core/utils/app_logger.dart';

class LocalDatabaseService {
  static final LocalDatabaseService _instance = LocalDatabaseService._internal();
  static LocalDatabaseService get instance => _instance;

  Isar? _isar;

  LocalDatabaseService._internal();

  Future<Isar> get database async {
    if (_isar != null) return _isar!;
    _isar = await _initDatabase();
    return _isar!;
  }

  Future<Isar> _initDatabase() async {
    if (kIsWeb) {
      throw UnsupportedError('Isar v3 does not support web. Running strictly online.');
    }
    
    try {
      final dir = await getApplicationDocumentsDirectory();
      return await Isar.open(
        [LocalProductSchema],
        directory: dir.path,
        name: 'zemen_offline_db',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize Isar database', e, stackTrace);
      rethrow;
    }
  }

  /// Close the database connection
  Future<void> close() async {
    if (_isar != null) {
      await _isar!.close();
      _isar = null;
    }
  }
}
