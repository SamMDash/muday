class CategoryModel {
  final String name;
  final bool isSelected;
  
  const CategoryModel({
    required this.name, 
    this.isSelected = false,
  });
  
  CategoryModel copyWith({
    String? name,
    bool? isSelected,
  }) {
    return CategoryModel(
      name: name ?? this.name,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}