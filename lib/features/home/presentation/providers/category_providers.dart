import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/category_model.dart';

final brandProvider = StateNotifierProvider<CategoryNotifier, List<CategoryModel>>((ref) {
  return CategoryNotifier([
    CategoryModel(name: 'WOMEN', isSelected: true),
    CategoryModel(name: 'PLUS+CURVE', isSelected: false),
    CategoryModel(name: 'MEN', isSelected: false),
    CategoryModel(name: 'KIDS', isSelected: false),
    CategoryModel(name: 'BEAUTY', isSelected: false),
  ]);
});

final categoryProvider = StateNotifierProvider<CategoryNotifier, List<CategoryModel>>((ref) {
  return CategoryNotifier([
    CategoryModel(name: 'NEW IN', isSelected: true),
    CategoryModel(name: 'CLOTHING', isSelected: false),
    CategoryModel(name: 'SALE', isSelected: false),
    CategoryModel(name: 'NOVA DEALS', isSelected: false),
    CategoryModel(name: 'GIRLS', isSelected: false),
    CategoryModel(name: 'BOYS', isSelected: false),
  ]);
});

final shopLatestFilterProvider = StateNotifierProvider<CategoryNotifier, List<CategoryModel>>((ref) {
  return CategoryNotifier([
    CategoryModel(name: 'NEW IN', isSelected: true),
    CategoryModel(name: 'SALE', isSelected: false),
    CategoryModel(name: 'SETS', isSelected: false), // Shortened from "MATCHING SETS"
    CategoryModel(name: 'GRAPHICS', isSelected: false),
  ]);
});

class CategoryNotifier extends StateNotifier<List<CategoryModel>> {
  CategoryNotifier(super.categories);
  
  void selectCategory(int index) {
    state = [
      for (int i = 0; i < state.length; i++)
        state[i].copyWith(isSelected: i == index)
    ];
  }
}