import 'package:isar/isar.dart';

part 'local_product.g.dart';

@collection
class LocalProduct {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String remoteId;

  late String name;
  late String description;
  late double price;
  late String currency;
  late String category;
  late String brand;
  late String manufacturer;
  late String pricingStrategy;
  
  late List<String> images;
  late int countInStock;
  late double rating;
  late int numReviews;
  
  // Store comma-separated or JSON encoded strings if lists aren't supported directly, 
  // but Isar supports List<String> 
  late List<String> tags;
  double? discount;
  String? thumbnailUrl;
  
  late bool isNewArrival;
  late bool isBestseller;
  late bool isOnSale;
  late String status;
  
  String? sellerId;
  String? sellerName;
  late bool isVerifiedSeller;
  
  @Index()
  late DateTime lastUpdated;
}
