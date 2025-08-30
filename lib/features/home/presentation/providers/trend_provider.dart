import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/trend_model.dart';

final trendProvider = Provider<List<TrendModel>>((ref) {
  return [
    TrendModel(
      title: 'Summer Whites',
      imagePath:
          'https://images.pexels.com/photos/886521/pexels-photo-886521.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
      category: 'white',
    ),
    TrendModel(
      title: 'Florals',
      imagePath:
          'https://images.pexels.com/photos/1133957/pexels-photo-1133957.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
      category: 'floral',
    ),
    TrendModel(
      title: 'Fresh Pastels',
      imagePath:
          'https://images.pexels.com/photos/158063/bellingrath-gardens-alabama-landscape-scenic-158063.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
      category: 'pastel',
    ),
    TrendModel(
      title: 'BodyCtrl',
      imagePath:
          'https://images.pexels.com/photos/1386604/pexels-photo-1386604.jpeg?auto=compress&cs=tinysrgb&w=1260&h=750&dpr=1',
      category: 'fitness',
    ),
  ];
});
