/// Professional Fashion Nova-style category structure
///
/// Provides a template-based, maintainable, and scalable category management system
/// for e-commerce admin features. Use this for hierarchical navigation and analytics.
class FashionNovaCategories {
  /// Returns all category names for a given brand tab (e.g., 'HABESHA KEMIS', 'CHIFFON', etc.)
  static List<String> getCategoryNames(Map<String, CategoryStructure> categories) {
    return categories.keys.toList();
  }

  /// Returns all meta items for a given category
  static List<String> getMetaItems(Map<String, CategoryStructure> categories, String category) {
    return categories[category]?.metaItems ?? [];
  }

  /// Returns all section names for a given category
  static List<String> getSectionNames(Map<String, CategoryStructure> categories, String category) {
    return categories[category]?.sections.keys.toList() ?? [];
  }
  /// Category structure with grouped subcategories for HABESHA KEMIS tab
  static const Map<String, CategoryStructure> habeshaKemisCategories = {
    'NEW IN': CategoryStructure(
      metaItems: [
        'Shop All New In',
        'New In This Week',
        'Back In Stock',
        'Best Sellers',
        'Coming Soon',
      ],
      sections: {
        'By Category': [
          'New In Matching Sets',
          'New In Dresses',
          'New In Tops',
          'New In Bottoms',
          'New In Jeans',
          'New In Shoes',
          'New In Nova Luxe',
          'New In Jumpsuits',
          'New In Rompers',
          'New In Jackets',
          'New In Sweaters',
          'New In Swimwear',
          'New In Accessories',
          'New In Lingerie',
        ],
      },
    ),
    
    'CLOTHING': CategoryStructure(
      metaItems: [
        'All Clothing',
      ],
      sections: {
        'Shop By Category': [
          'Tops',
          'Matching Sets',
          'Dresses',
          'Bottoms',
          'Jeans',
          'Jackets',
          'Graphics',
          'Sweaters',
          'Jumpsuits',
          'Rompers',
          'Skirts',
          'Swimwear',
          'Activewear',
          'Loungewear',
          'Scrubs',
          'Gift Bags',
        ],
        'Shop By Occasion': [
          'Going Out Outfits',
          'Vacation Outfits',
          'Office Outfits',
          'Graduation Outfits',
          'Everyday Outfits',
          'Date Night Outfits',
          'Concert Outfits',
          'Prom & Party Outfits',
        ],
        'Shop By Trend': [
          'The White Affair',
          'Pride Shop',
          'Island Escape',
          'Hotel Paradiso',
          'Florals',
          'Fresh Pastels',
          'Resort',
          'Linen',
          'Crochet',
          'Snatched',
          'Boho Chic',
          'Old Money',
          'Leopard',
          'Femme & Flirty',
          'Y2K Brands',
          'FN X Janet Guzman',
        ],
        'Shop Nova Brands': [
          'Nova Luxe',
          'Nova Swim',
          'Nova Sport',
          'Nova Chiffon',
          'Nova Leather',
          'Nova Jewellery',
        ],
      },
    ),
    
    'SALE': CategoryStructure(
      metaItems: [
        'Shop All Sale',
        '80% Blowout Sale',
        'New To Sale',
      ],
      sections: {
        'Shop By Price': [
          '\$5 & Under Sale',
          '\$9 & Under Sale',
          '\$15 & Under Sale',
          '\$18 & Under Sale',
        ],
        'Shop By Category': [
          'Sale Matching Sets',
          'Sale Dresses',
          'Sale Tops',
          'Sale Bottoms',
          'Sale Jeans',
          'Sale Jumpsuits',
          'Sale Rompers',
          'Sale Shoes',
          'Sale Accessories',
          'Sale Swimwear',
          'Sale Lingerie',
          'Sale Jackets',
          'Sale Sweaters',
        ],
      },
    ),
    
    'NOVA DEALS': CategoryStructure(
      metaItems: [
        'Shop All Deals',
      ],
      sections: {
        'Shop by Category': [
          'Dress Deals',
          'Tops Deals',
          'Jeans Deals',
          'Bottoms Deals',
          'Swim Deals',
          'Hoodies & Jogger Deals',
          'Matching Set Deals',
          'Jumpsuit Deals',
          'Shoe Deals',
          'Lingerie Deals',
          'Sleepwear Deals',
          'Accessory Deals',
          'Scrubs',
        ],
        'Shop by Price': [
          '\$5 & Under Deals',
          '\$10 & Under Deals',
          '\$15 & Under Deals',
          '\$20 & Under Deals',
        ],
      },
    ),
    
    'SWIM': CategoryStructure(
      metaItems: [
        'Shop All Swimwear',
        'New In Swimwear',
        'Deals In Swimwear',
        'Back In Stock Swimwear',
        'Sale Swimwear',
      ],
      sections: {
        'Shop By Style': [
          'Bikini Sets',
          'One-Piece Swimwear',
          'Three-Piece Swim Sets',
          'Cover-Ups',
          'Beach Club',
          'Bikini Tops',
          'Bikini Bottoms',
          'Swimwear Separates',
        ],
        'Shop By Coverage': [
          'Full Coverage',
          'Moderate Coverage',
          'Micro & Minimal Coverage',
        ],
        'Shop By Trend': [
          'Coconut Girl',
          'High Cut & High Waisted Swimwear',
          'Crochet Collection',
          'Femme & Flirty',
          'Old Money',
          'Vacation Getaway',
        ],
        'Shop By Color': [
          'Black Swimwear',
          'Pink Swimwear',
          'Red Swimwear',
          'Neutral Swimwear',
        ],
      },
    ),
    
    'WEDDING SUITES': CategoryStructure(
      metaItems: [
        'Shop All Bridal Suite',
      ],
      sections: {
        'Bride': [
          'Bachelorette',
          'Bridal Shower',
          'Courthouse Wedding',
          'Rehearsal Dinner',
          'Main Event',
          'Second Look',
          'Honeymoon Suite',
          'Bridal Lingerie',
          'Bridal Shoes & Accessories',
        ],
        'Bridesmaids': [
          'Dresses',
          'Bachelorette',
          'Shoes & Accessories',
        ],
        'Wedding Guests': [
          'Black Tie Guest',
          'Daytime Guest',
        ],
      },
    ),
    
    'DRESSES': CategoryStructure(
      metaItems: [
        'Shop All Dresses',
        'New In Dresses',
        'Back In Stock Dresses',
        'Dresses Deals',
        'Nova Luxe Dresses',
        'Sale Dresses',
      ],
      sections: {
        'Shop By Occasion': [
          'Formal Dresses',
          'Going Out Dresses',
          'Birthday Dresses',
          'Prom Dresses',
          'Bridesmaid Dresses',
          'Bridal Dresses',
          'Cocktail Dresses',
          'Vacation Dresses',
          'Weekend Dresses',
        ],
        'Shop By Style': [
          'Short & Mini Dresses',
          'Midi Dresses',
          'Maxi Dresses',
          'Gowns',
          'Sexy Dresses',
          'Bodycon Dresses',
          'Femme & Flirty Dresses',
        ],
        'Shop By Trend': [
          'Lace Dresses',
          'Summer Dresses',
          'Floral Dresses',
          'Linen Dresses',
          'Crochet Dresses',
          'Bandage Dresses',
          'Denim Dresses',
          'Snatched Dresses',
        ],
        'Shop By Color': [
          'White Dresses',
          'Black Dresses',
          'Pink Dresses',
          'Red Dresses',
          'Blue Dresses',
          'Yellow Dresses',
          'Brown Dresses',
          'Gold Dresses',
        ],
      },
    ),
    
    'MATCHING SETS': CategoryStructure(
      metaItems: [
        'Shop All Matching Sets',
        'New In Matching Sets',
        'Back In Stock Matching Sets',
        'Matching Sets Deals',
        'Sale Matching Sets',
      ],
      sections: {
        'Shop By Occasion': [
          'Going Out Sets',
          'Everyday Sets',
          'Lounge Sets',
          'Birthday Sets',
          'Sexy Sets',
          'Vacation Sets',
          'Streetwear Sets',
          'Office Sets',
        ],
        'Shop By Style': [
          'Skirt Sets',
          'Pant Sets',
          'Short Sets',
          'Capri Sets',
          'Blazer & Vest Sets',
          'Sweatshirt Sets',
        ],
        'Shop By Trend': [
          'Festival Sets',
          'Crochet Set',
          'Linen Sets',
          'Denim Sets',
          'Sporty Sets',
          'Femme & Flirty Sets',
        ],
        'Shop By Color': [
          'White Sets',
          'Black Sets',
          'Pink Sets',
          'Red Sets',
          'Yellow Sets',
          'Neutral Sets',
        ],
      },
    ),
    
    'TOPS': CategoryStructure(
      metaItems: [
        'Shop All Tops',
        'New In Tops',
        'Back In Stock Tops',
        'Tops Deals',
        'Sale Tops',
      ],
      sections: {
        'Shop By Style': [
          'Graphic Tops',
          'Shirts & Blouses',
          'Bodysuits',
          'Crop Tops',
          'Hoodies & Sweatshirts',
          'Corsets',
          'Sweaters',
          'Tank Tops',
          'Strapless Tops',
        ],
        'Shop By Occasion': [
          'Going Out Tops',
          'Everyday Tops',
          'Sexy Tops',
          'Brunch Tops',
          'Date Night Tops',
          'Office Tops',
          'Streetwear Tops',
          'Vacation Tops',
        ],
        'Shop By Trend': [
          'Linen Tops',
          'Crochet Tops',
          'Femme & Flirty Tops',
          'Halter Tops',
          'Denim Tops',
          'Backless Tops',
          'White Tops',
          'Black Tops',
        ],
        'Shop By Graphics': [
          'All Graphic Tops',
          'New In',
          'Music',
          'Entertainment',
          'Pop Culture',
          'Sports',
          'Destination',
          'Character Shop',
        ],
      },
    ),
    
    'JEANS': CategoryStructure(
      metaItems: [
        'Shop All Jeans',
        'New In Jeans',
        'Back In Stock Jeans',
        'Jeans Deals',
        'Sale Jeans',
      ],
      sections: {
        'Shop By Style': [
          'Booty Shaping Jeans',
          'Denim Shorts',
          'High Waisted Jeans',
          'Mid Rise Jeans',
          'Low Rise Jeans',
          'Tall Jeans',
          'Short Jeans',
          'Denim Jackets',
        ],
        'Shop By Trend': [
          'Jorts',
          'Cargo & Carpenter Jeans',
          'Baggy Jeans',
          'Denim on Denim',
          'Cuffed Jeans',
          'Ripped Jeans',
          'Printed Jeans',
          'Embellished Jeans',
          'High Rise Straight Jeans',
        ],
        'Shop By Fit': [
          'Straight Leg Jeans',
          'Flare Jeans',
          'Wide Leg Jeans',
          'Barrel Jeans',
          'Skinny Jeans',
          'Bootcut Jeans',
        ],
        'Shop By Color': [
          'White Jeans',
          'Black Jeans',
          'Light Wash Jeans',
          'Medium Wash Jeans',
          'Dark Wash Jeans',
          'Acid Wash Jeans',
        ],
      },
    ),
    
    'SHOES': CategoryStructure(
      metaItems: [
        'Shop All Shoes',
        'New In Shoes',
        'Back In Stock Shoes',
        'Shoe Deals',
        'Sale Shoes',
      ],
      sections: {
        'Shop By Style': [
          'Heels',
          'Sandals',
          'Wedges',
          'Slides',
          'Boots',
          'Sneakers',
          'Pumps',
          'Mules',
          'Slippers',
        ],
        'Shop By Trend': [
          'Vacation Shoes',
          'Thong Heels',
          'Animal Print Shoes',
          'Cowboy Boots',
          'Formal Heels',
          'Ballet Flats & Loafers',
          'Kitten Heels',
          'Slingback Shoes',
          'Strappy Heels',
        ],
        'Shop By Heel Height': [
          'Flat (0"-1")',
          'Low Heels (1"-2")',
          'Mid Heels (2"-3")',
          'High Heels (3"-4")',
          'Ultra High Heels (4"+)',
        ],
        'Shop By Color': [
          'Clear Heels',
          'Black Shoes',
          'Gold Shoes',
          'White Shoes',
          'Nude Shoes',
          'Pink Shoes',
          'Red Shoes',
          'Brown Shoes',
        ],
      },
    ),
    
    'BOTTOMS': CategoryStructure(
      metaItems: [
        'Shop All Bottoms',
        'New In Bottoms',
        'Back In Stock Bottoms',
        'Bottom Deals',
        'Sale Bottoms',
      ],
      sections: {
        'Pants': [
          'Shop All Pants',
          'Trousers & Dress Pants',
          'Wide Leg Pants',
          'Flare Pants',
          'Leggings',
          'Track Pants',
          'Cargo Pants',
          'Sweatpants',
        ],
        'Skirts': [
          'Shop All Skirts & Skorts',
          'Skorts',
          'Bubble Hem Skirts',
          'Micro Mini Skirts',
          'Midi Skirts',
          'Satin Skirts',
          'Maxi Skirts',
          'Denim Skirts',
        ],
        'Shorts': [
          'Shop All Shorts',
          'Jorts',
          'Denim Shorts',
          'Bloomer Shorts',
          'Hot Shorts',
          'Biker Shorts',
          'Fleece Shorts',
        ],
        'Shop by Trend': [
          'Vacation Bottoms',
          'Linen Bottoms',
          'Capris Bottoms',
          'Boxer Shorts',
          'Bubble Hem Bottoms',
          'Sporty Bottoms',
          'Faux Leather Bottoms',
        ],
      },
    ),
    
    'JUMPSUITS & ROMPERS': CategoryStructure(
      metaItems: [
        'Shop All Jumpsuits & Rompers',
        'New In Jumpsuits & Rompers',
        'Back In Stock Jumpsuits & Rompers',
        'Jumpsuit & Romper Deals',
        'Sale Jumpsuits & Rompers',
      ],
      sections: {
        'Jumpsuits': [
          'All Jumpsuits',
          'Sexy Jumpsuits',
          'Snatched Jumpsuits',
          'Denim Jumpsuits',
          'Wide Leg Jumpsuits',
          'Long Sleeve Jumpsuits',
          'Capri Jumpsuits',
          'Linen Jumpsuits',
        ],
        'Rompers': [
          'Shop All Rompers',
          'Sexy Rompers',
          'Denim Rompers',
          'Snatched Rompers',
          'Sporty Rompers',
          'Linen Rompers',
        ],
        'Shop By Occasion': [
          'Vacation Jumpsuits & Rompers',
          'Going Out Jumpsuits & Rompers',
          'Everyday Jumpsuits & Rompers',
          'Birthday Jumpsuits & Rompers',
          'Office Jumpsuits & Rompers',
          'Cocktail Jumpsuits & Rompers',
          'Brunch Jumpsuits & Rompers',
        ],
        'Shop By Color': [
          'White Jumpsuits & Rompers',
          'Black Jumpsuits & Rompers',
          'Pink Jumpsuits & Rompers',
          'Red Jumpsuits & Rompers',
          'Brown Jumpsuits & Rompers',
        ],
      },
    ),
    
    'JACKETS': CategoryStructure(
      metaItems: [
        'Shop All Jackets',
        'New In Jackets',
        'Jacket Deals',
        'Back In Stock Jackets',
        'Sale Jackets',
      ],
      sections: {
        'Shop By Style': [
          'Trench Coats',
          'Blazers',
          'Lightweight Jackets',
          'Bomber Jackets',
          'Puffer Jackets',
          'Shackets',
          'Vests',
          'Long Length Jackets',
        ],
        'Shop By Fabric': [
          'Denim Jackets',
          'Faux Leather Jackets',
          'Windbreaker Jackets',
          'Wool Blend Coats',
          'Faux Fur Coats',
          'Faux Suede Jackets',
        ],
        'Shop By Trend': [
          'Quiet Luxury Jackets',
          'Boxy Jackets',
          'Moto Jackets',
          'Animal Print Jackets',
          'Cold Weather Jackets',
        ],
        'Shop By Color': [
          'Black Jackets',
          'Brown Jackets',
          'White Jackets',
          'Red Jackets',
          'Blue Jackets',
          'Pink Jackets',
        ],
      },
    ),
    
    'LINGERIE & SLEEP': CategoryStructure(
      metaItems: [
        'Shop All Lingerie & Intimates',
        'New In Lingerie',
        'Back In Stock Lingerie',
        'Lingerie Deals',
        'Sleep Deals',
        '3 For \$9 Panties',
        'Sale Lingerie',
      ],
      sections: {
        'Sleepwear': [
          'Shop All Sleepwear',
          'New In Sleepwear',
          'Pajama Sets',
          'Pajama Rompers & Jumpsuits',
        ],
        'Sexy Lingerie': [
          'Shop All Lingerie',
          'Sexy Lingerie',
          'Lingerie Sets',
          'Babydolls',
          'Teddies',
          'Bodystockings',
          'Black Lingerie',
        ],
        'Everyday Intimates': [
          'Shop All Intimates',
          'Panties',
          'Shapewear',
          'Underwire Bras',
          'Wireless Bras & Bralettes',
          'Solutionwear Pasties & Tops',
          'Thongs & G-Strings',
          'Cheeky Panties',
        ],
        'Shop By Trend': [
          'BDSM Lingerie',
          'Crotchless & Open Cup',
          'Bra & Panty Separates',
          'Sexy Bedroom Accessories',
          'Tights & Stockings',
        ],
      },
    ),
    
    'ACCESSORIES': CategoryStructure(
      metaItems: [
        'Shop All Accessories',
        'New In Accessories',
        'Back In Stock Accessories',
        'Accessories Deals',
        'Sale Accessories',
      ],
      sections: {
        'Jewelry': [
          'Shop All Jewelry',
          'Earrings',
          'Necklaces',
          'Bracelets',
          'Rings',
          'Silver Jewelry',
          'Gold Jewelry',
        ],
        'Sunglasses': [
          'Shop All Sunglasses',
          'Oversized Sunglasses',
          'Cat Eye Sunglasses',
          'Square Sunglasses',
          'Black Sunglasses',
          'Blue Light & Clear Glasses',
          'Shield Sunglasses',
          'Aviator Sunglasses',
        ],
        'Bags': [
          'Shop All Bags',
          'Crossbody Bags',
          'Clutch Bags',
          'Mini Bags',
          'Shoulder Bags',
          'Evening Bags',
          'Oversized Bags',
        ],
        'Accessories': [
          'Hats',
          'Socks & Tights',
          'Belts & Chain Belts',
          'Hair Accessories',
        ],
        'Trending Accessories': [
          'Festival Accessories',
          'Vacation Accessories',
        ],
      },
    ),
    
    'ACTIVEWEAR': CategoryStructure(
      metaItems: [
        'Shop All Activewear',
        'New In Activewear',
        'Sale Activewear',
      ],
      sections: {
        'Shop By Style': [
          'Activewear Sets',
          'Jumpsuits & Rompers',
          'Active Tops & Jackets',
          'Running & Biker Shorts',
          'Workout Leggings',
          'Sports Bras',
        ],
        'Shop By Activity': [
          'Hot Girl Walk',
          'Running Errands',
          'Racquet Club',
          'Pilates',
          'Hot Yoga',
        ],
        'Shop By Fabric': [
          'High Compression',
          'Seamless',
          'Ribbed',
          'Low Compression',
        ],
        'Shop By Color': [
          'Black Activewear',
          'Pink Activewear',
          'Gray Activewear',
          'White Activewear',
          'Blue Activewear',
        ],
      },
    ),
    
    'NOVA LUXE': CategoryStructure(
      metaItems: [
        'Shop All Nova Luxe',
        'New In Nova Luxe',
        'Back In Stock Nova Luxe',
        'Sale Nova Luxe',
      ],
      sections: {
        'Shop By Style': [
          'Luxe Dresses',
          'Luxe Matching Sets',
          'Luxe Tops',
          'Luxe Bottoms',
          'Luxe Shoes & Accessories',
          'Luxe Outerwear',
        ],
        'Shop By Occasion': [
          'Bridal',
          'Red Carpet',
          'Going Out',
          'Birthday',
          'Wedding Guest',
          'Vacation',
          'Cocktail Dresses',
          'Brunch & Luncheon',
        ],
        'Shop By Trend': [
          'Sequins',
          'Feathers',
          'Matching Separates',
          'Suiting',
        ],
        'Shop By Color': [
          'Black',
          'White',
          'Pink',
          'Red',
        ],
      },    ),
  };

  /// Category structure with grouped subcategories for CHIFFON tab
  static const Map<String, CategoryStructure> chiffonCategories = {
    'NEW IN': CategoryStructure(
      metaItems: [
        'New Arrivals',
        'Best Sellers',
        'Back In Stock',
        'Coming Soon',
      ],
      sections: {
        'By Category': [
          'New In Matching Sets',
          'New In Tops',
          'New In Jeans',
          'New In Pants',
          'New In Graphics',
          'New In Shorts & Swim',
          'New In Hoodies & Sweats',
          'New In Accessories & Shoes',
        ],
      },
    ),

    'CLOTHING': CategoryStructure(
      metaItems: [
        'Shop All Clothing',
        'New Arrivals',
        'Shop Chiffon DEALS',
        'Sale',
        'All Clothing',
      ],
      sections: {
        'Shop By Category': [
          'Matching Sets',
          'Tops',
          'Jeans',
          'Shorts',
          'Pants',
          'Blazers & Suiting',
          'Graphics',
          'Hoodies & Sweats',
          'Swim',
          'Jackets & Coats',
          'Activewear',
          'Sweaters',
          'Accessories',
          'Loungewear',
          'Underwear & Socks',
          'Shoes',
        ],
        'Shop By Occasion': [
          'Vacation Shop',
          'Formal Shop',
          'Going Out',
          'Casual',
        ],
        'Shop By Trend': [
          'Father\'s Day Collection',
          'From The City',
          'The 90\'s Edit',
          'Kickback',
          'Rodeo Club',
          'Hi-Tide Resort',
          'Day Club',
          'Block Party',
          'Streetwear',
          'Vintage & Washed',
          'Oversized',
          'Y2K Brands',
        ],
      },
    ),

    'SALE': CategoryStructure(
      metaItems: [
        'Shop All Sale',
        'New In Sale',
      ],
      sections: {
        'Shop By Price': [
          '\$5 & Under Sale',
          '\$10 & Under Sale',
          '\$15 & Under Sale',
          '\$18 & Under Sale',
        ],
        'Shop By Category': [
          'Sale Graphic Tees',
          'Sale Jeans',
          'Sale Tops',
          'Sale Bottoms',
          'Sale Hoodies & Sweats',
          'Sale Accessories',
        ],
      },
    ),

    'NOVA DEALS': CategoryStructure(
      metaItems: [
        'Shop All Deals',
        'New In Deals',
        'Best Selling Deals',
      ],
      sections: {
        'Shop By Category': [
          'Tops Deals',
          'Matching Sets Deals',
          'Hoodies & Sweats Deals',
          'Jeans Deals',
          'Pants & Joggers Deals',
          'Suiting Deals',
          'Jackets & Coats Deals',
        ],
      },
    ),

    'MATCHING SETS': CategoryStructure(
      metaItems: [
        'Shop All Matching Sets',
        'New In Matching Sets',
        'Matching Sets Deals',
        'Sale Matching Sets',
      ],
      sections: {
        'Shop By Style': [
          'Short Sets',
          'Pant Sets',
          'Fleece Sets',
          'Suiting',
        ],
        'Shop By Occasion': [
          'Casual Sets',
          'Going Out Sets',
          'Vacation Sets',
        ],
        'Shop By Trend': [
          'Printed & Pattern Sets',
          'Swim Sets',
          'Tyson Collection Sets',
        ],
      },
    ),

    'TOPS': CategoryStructure(
      metaItems: [
        'Shop All Tops',
        'New In Tops',
        'Tops Deals',
        'Sale Tops',
      ],
      sections: {
        'Shop By Style': [
          'Graphic Tops',
          'Button Ups',
          'Tanks',
          'Hoodies',
          'Polos',
          'Overshirts',
          'Sweaters & Cardigans',
        ],
        'Shop By Occasion': [
          'Casual Tees & Tops',
          'Streetwear Tops',
          'Vacation Tops',
          'Everyday Essentials',
          'Lounge',
        ],
        'Shop By Trend': [
          'Matching Sets',
          'Oversized Tops',
          'Vintage & Washed Tops',
          'Printed & Pattern Tops',
          'Jerseys',
          'Black Tops',
          'Striped Tops',
        ],
        'Jackets': [
          'Shop All Jackets',
          'Lightweight Jackets',
          'Trucker Jackets',
          'Blazers',
          'Bomber & Varsity Jackets',
          'Nylon Jackets',
        ],
      },
    ),

    'GRAPHICS': CategoryStructure(
      metaItems: [
        'Shop All Graphics',
        'New In Graphics',
        'Best Sellers',
        'Sale Graphics',
      ],
      sections: {
        'Shop By Style': [
          'Short Sleeve Graphics',
          'Oversized Fit Graphics',
          'Sleeveless Graphics',
          'Fleece Graphics',
        ],
        'Shop By Genre': [
          'Music',
          'TV & Movies',
          'Comics',
          'Art + Design',
          'Pop Culture',
          'Sports',
          'Food & Beverage',
        ],
        'Shop By Trend': [
          'Festival',
          'Hip-Hop & Rap',
          'Verbiage',
          'Cartoons',
          'Destination',
        ],
      },
    ),

    'JEANS': CategoryStructure(
      metaItems: [
        'Shop All Jeans',
        'New In Jeans',
        'Best Sellers',
        'Jean Deals',
        'Sale Jeans',
      ],
      sections: {
        'Shop By Fit': [
          'Straight Jeans',
          'Baggy Jeans',
          'Slim Jeans',
          'Skinny Jeans',
        ],
        'Shop By Style': [
          'Stacked Jeans',
          'Flare Jeans',
          'Cargo Jeans',
          'Ripped Jeans',
          'Non Ripped Jeans',
          'Denim Shorts',
        ],
        'Shop By Trend': [
          'Vintage Jeans',
          'Black Jeans',
          'Destroyed Jeans',
          'Frayed Jeans',
          'Rigid Jeans',
        ],
      },
    ),

    'PANTS': CategoryStructure(
      metaItems: [
        'Shop All Pants',
        'New In Pants',
        'Best Sellers',
        'Pant Deals',
        'Sale Bottoms',
      ],
      sections: {
        'Shop By Fit': [
          'Straight Pants',
          'Baggy Pants',
          'Slim Pants',
          'Skinny Pants',
          'Shorts',
        ],
        'Shop By Style': [
          'Casual Pants',
          'Dress Pants',
          'Flare Pants',
          'Pull-On Pants',
          'Cargo Pants',
          'Sweatpants',
        ],
        'Shop By Trend': [
          'Matching Sets',
          'Black Pants',
          'Pleated Pants',
          'Faux Leather Pants',
          'Camo Pants',
          'Nylon Pants',
        ],
      },
    ),

    'SHORTS & SWIM': CategoryStructure(
      metaItems: [
        'Shop All Shorts & Swim',
        'New In Shorts & Swim',
        'Sale Shorts & Swim',
      ],
      sections: {
        'Shorts': [
          'Shop All Shorts',
          'Casual Shorts',
          'Denim Shorts',
          'Fleece Shorts',
        ],
        'Swim': [
          'Shop All Swim Trunks',
          'Solid Swim Trunks',
          '7\'\' Classic Length Swim Trunks',
          '6\'\' Mid Length Swim Trunks',
        ],
        'Shop By Trend': [
          'Matching Short Sets',
          'Matching Swim Short Sets',
          'Vacation Shorts',
          'Cargo Shorts',
        ],
      },
    ),

    'HOODIES & SWEATS': CategoryStructure(
      metaItems: [
        'Shop All Hoodies & Sweats',
        'New In Hoodies & Sweats',
        'Back In Stock',
        'Hoodies & Sweats Deals',
        'Sale Hoodies & Sweats',
      ],
      sections: {
        'Shop By Style': [
          'Hoodies & Sweatshirts',
          'Graphic Hoodies',
          'Zip-Up Hoodies',
          'Sweatpants & Joggers',
          'Sweatshorts',
        ],
        'Shop By Trend': [
          'Tyson Collection',
          'Matching Sets',
          'Graphics',
          'Oversized Fleece',
          'Flared Sweatpants',
          'Cargo Sweatpants',
        ],
      },
    ),

    'ACCESSORIES': CategoryStructure(
      metaItems: [
        'Shop All Accessories',
        'New In Accessories',
        'Best Sellers',
        'Accessory Deals',
        'Sale Accessories',
      ],
      sections: {
        'Shop By Category': [
          'Jewelry',
          'Hats',
          'Sunglasses',
          'Slides & Shoes',
          'Bags',
          'Underwear',
          'Socks',
        ],
      },
    ),

    'PLUS': CategoryStructure(
      metaItems: [
        'Shop All Plus',
        'New In Chiffon Plus',
        'Best Selling Chiffon Plus',
        'Chiffon Plus Deals',
        'Sale',
      ],
      sections: {
        'Shop By Style': [
          'Tops',
          'Jeans',
          'Bottoms',
          'Graphic Tees',
          'Jackets & Outerwear',
          'Hoodies & Sweats',
          'Fleece Bottoms',
        ],
      },
    ),
  };

  /// Category structure with grouped subcategories for LEATHER tab
  static const Map<String, CategoryStructure> leatherCategories = {
    'NEW IN': CategoryStructure(
      metaItems: [],
      sections: {},
    ),

    'CLOTHING': CategoryStructure(
      metaItems: [
        'Shop All Clothing',
        'New Arrivals',
        'Nova Deals',
        'Sale Clothing',
      ],
      sections: {
        'Girls': [
          'Shop All Girls',
          'Matching Sets',
          'Dresses',
          'Graphic Tops',
          'Tops',
          'Skirts',
          'Jeans',
          'Shoes & Accessories',
        ],
        'Boys': [
          'Shop All Boys',
          'Graphic Tees',
          'Tops',
          'Shorts & Swim',
          'Jeans',
          'Hoodies & Sweatshirts',
          'Matching Sets',
        ],
        'Summer Shop': [
          'Summer Vacay',
          'Cool Calm & Cargo',
          'Daily Denim',
          'Everyday Swag',
          'Cool Leather Graphics',
          'Swimwear',
        ],
        'Shop By Trend': [
          'Character Shop',
          'Mommy & Me',
          'Dad & Me',
          'Southern Charm',
        ],
      },
    ),

    'SALE': CategoryStructure(
      metaItems: [],
      sections: {},
    ),

    'NOVA DEALS': CategoryStructure(
      metaItems: [
        'Shop All Deals',
      ],
      sections: {
        'Shop By Category': [
          'Matching Sets Deals',
          'Sweaters & Sweatshirts Deals',
          'Graphics Deals',
          'Jackets Deals',
          'Tops Deals',
          'Bottoms Deals',
        ],
      },
    ),

    'GIRLS': CategoryStructure(
      metaItems: [
        'Shop All Girls',
        'New In Girls',
        'Nova Deals',
        'Sale Girls',
      ],
      sections: {
        'Shop By Style': [
          'Matching Sets',
          'Dresses',
          'Shoes',
          'Jumpsuits & Rompers',
          'Accessories',
        ],
        'Tops': [
          'Shop All Tops',
          'Graphic Tops',
          'Jackets',
          'Sweaters',
          'Hoodies & Sweatshirts',
        ],
        'Bottoms': [
          'Shop All Bottoms',
          'Cargos & Joggers',
          'Pants & Leggings',
          'Jeans',
          'Skirts',
          'Shorts',
        ],
        'Summer Shop': [
          'Summer Vacay',
          'Cool Calm & Cargo',
          'Daily Denim',
          'Everyday Swag',
          'Cool Leather Graphics',
          'Swimwear',
        ],
        'Shop By Trend': [
          'Character Shop',
          'Mommy & Me',
          'Southern Charm',
        ],
      },
    ),

    'BOYS': CategoryStructure(
      metaItems: [
        'Shop All Boys',
        'New In Boys',
        'Back In Stock Boys',
        'Nova Deals',
        'Sale Boys',
      ],
      sections: {
        'Tops': [
          'Shop All Tops',
          'Graphic Tops',
          'Hoodies & Sweatshirts',
          'Jackets & Outerwear',
        ],
        'Bottoms': [
          'Shop All Bottoms',
          'Jeans',
          'Pants',
          'Cargos & Joggers',
          'Shorts & Swim',
        ],
        'Summer Shop': [
          'Summer Vacay',
          'Cool Calm & Cargo',
          'Daily Denim',
          'Everyday Swag',
          'Cool Leather Graphics',
          'Swimwear',
        ],
        'Shop By Trend': [
          'Character Shop',
          'Matching Sets',
          'Dad & Me',
        ],
      },
    ),
  };

  /// Category structure with grouped subcategories for JEWELLERY tab
  static const Map<String, CategoryStructure> jewelleryCategories = {
    'NOVA JEWELLERY': CategoryStructure(
      metaItems: [
        'Shop All',
        'Glow Effect',
      ],
      sections: {
        'Lip': [
          'Lip Liner',
          'Lip Gloss',
        ],
        'Eye': [
          'Makeup Brushes & Tools',
        ],
      },
    ),

    'MAKEUP': CategoryStructure(
      metaItems: [
        'Shop All Makeup',
        'Shop All Beauty',
        'Travel & Mini Size',
        'Makeup Bags',
      ],
      sections: {
        'Lips': [
          'Shop All Lips',
          'Lipstick',
          'Lip Gloss',
          'Lip Liner',
        ],
        'Eyes': [
          'Shop All Eyes',
          'Eyeshadow Palettes',
          'Lashes',
          'Eyeliner',
          'Mascara',
        ],
        'Face': [
          'Shop All Face',
          'Face Palettes',
          'Brows',
          'Highlighter',
          'Bronzer',
        ],
        'Brushes & Tools': [
          'Shop All Brushes & Tools',
          'Makeup Brushes',
          'Lash Tools',
          'Makeup Bags',
        ],
        'Trending Brands': [
          'NovaBeauty',
          'Maven',
        ],
      },
    ),

    'HAIR': CategoryStructure(
      metaItems: [
        'Shop All Hair',
      ],
      sections: {
        'Shop By Product': [
          'Hair Extensions',
          'Shampoo & Dry Shampoo',
          'Leave In Products',
          'Hair Accessories',
        ],
      },
    ),

    'NAILS': CategoryStructure(
      metaItems: [],
      sections: {},
    ),

    'SKINCARE': CategoryStructure(
      metaItems: [
        'Shop All Skincare',
      ],
      sections: {
        'Body': [
          'Body Lotion',
          'Body Treatments',
        ],
      },
    ),
  };

  /// Get structured category data based on brand tab
  static CategoryStructure? getCategoryStructure(String category, String brand) {
    final Map<String, CategoryStructure>? brandCategories = _getBrandCategories(brand);
    return brandCategories?[category.toUpperCase()];
  }
  
  /// Get all category names for a brand
  static List<String> getAllCategoryNames(String brand) {
    final Map<String, CategoryStructure>? brandCategories = _getBrandCategories(brand);
    return brandCategories?.keys.toList() ?? [];
  }
  
  /// Check if category has structured data for a brand
  static bool hasStructuredCategory(String category, String brand) {
    final Map<String, CategoryStructure>? brandCategories = _getBrandCategories(brand);
    return brandCategories?.containsKey(category.toUpperCase()) ?? false;
  }

  /// Get brand categories map
  static Map<String, CategoryStructure>? _getBrandCategories(String brand) {
    switch (brand.toUpperCase()) {
      case 'HABESHA KEMIS':
        return habeshaKemisCategories;
      case 'CHIFFON':
        return chiffonCategories;
      case 'LEATHER':
        return leatherCategories;
      case 'JEWELLERY':
        return jewelleryCategories;
      default:
        return habeshaKemisCategories; // Default fallback
    }  }
}

/// Data structure for category organization
class CategoryStructure {
  final List<String> metaItems;
  final Map<String, List<String>> sections;
  
  const CategoryStructure({
    this.metaItems = const [],
    required this.sections,
  });
}
