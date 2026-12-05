class FoodItem {
  // The current catalog has no category field. Require a named rice meal or
  // an explicit rice accompaniment rather than treating every item as a meal.
  static final _completeMealName = RegExp(
    r'\b(?:rice meal|rice bowl|\w+silog)\b|(?:\+|&)\s+(?:[\w]+\s+)*rice\b',
    caseSensitive: false,
  );
  final String id;
  final String name;
  final String carinderiaName;
  final String? carinderiaId;
  final int price;
  final double rating;
  final int reviewCount;
  final String walkTime;
  final String perk;
  final String statusNote;
  final bool isReportedPrice;
  final bool hasPork;
  final bool hasKnownPorkStatus;
  final bool isVegetarianFriendly;
  final String imageUrl;

  bool get isCompleteMeal => _completeMealName.hasMatch(name);
  bool get isSnackOrSide => RegExp(
    r'^banana rhum[- ]?a\b|\b(?:snack|side)\b',
    caseSensitive: false,
  ).hasMatch(name);
  bool get includesRice =>
      isCompleteMeal &&
      RegExp(r'\brice\b', caseSensitive: false).hasMatch(name);

  const FoodItem({
    required this.id,
    required this.name,
    required this.carinderiaName,
    this.carinderiaId,
    required this.price,
    required this.rating,
    required this.reviewCount,
    required this.walkTime,
    required this.perk,
    required this.statusNote,
    this.isReportedPrice = false,
    required this.hasPork,
    this.hasKnownPorkStatus = true,
    required this.isVegetarianFriendly,
    required this.imageUrl,
  });

  factory FoodItem.fromMap(String id, Map<String, dynamic> m) {
    final verifiedPrice = m['lastPriceUpdateId'] is String;
    return FoodItem(
      id: id,
      name: (m['name'] ?? '') as String,
      carinderiaName: (m['carinderiaName'] ?? '') as String,
      carinderiaId: m['carinderiaId'] is String
          ? m['carinderiaId'] as String
          : null,
      price: (m['price'] as num?)?.toInt() ?? 0,
      rating: (m['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (m['reviewCount'] as num?)?.toInt() ?? 0,
      walkTime: (m['walkTime'] ?? '') as String,
      perk: (m['perk'] ?? '') as String,
      statusNote: verifiedPrice
          ? 'Verified price update'
          : (m['statusNote'] ?? '') as String,
      isReportedPrice:
          !verifiedPrice && ((m['isReportedPrice'] ?? false) as bool),
      hasPork: m['hasPork'] == true,
      hasKnownPorkStatus: m['hasPork'] is bool,
      isVegetarianFriendly: (m['isVegetarianFriendly'] ?? false) as bool,
      imageUrl: (m['imageUrl'] ?? '') as String,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'carinderiaName': carinderiaName,
    if (carinderiaId != null) 'carinderiaId': carinderiaId,
    'price': price,
    'rating': rating,
    'reviewCount': reviewCount,
    'walkTime': walkTime,
    'perk': perk,
    'statusNote': statusNote,
    'isReportedPrice': isReportedPrice,
    'hasPork': hasPork,
    'isVegetarianFriendly': isVegetarianFriendly,
    'imageUrl': imageUrl,
  };
}

const sampleSulitFinds = [
  FoodItem(
    id: '1',
    name: 'Beef Steak + Rice',
    carinderiaName: "J. Allen's Carinderia",
    price: 75,
    rating: 4.8,
    reviewCount: 34,
    walkTime: '4 min walk · J. Barlin St.',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '2',
    name: 'Combo 2 (Bacon, Spam, Egg & Rice)',
    carinderiaName: 'Lovelite',
    price: 85,
    rating: 4.7,
    reviewCount: 41,
    walkTime: '3 min walk · Asturias St.',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1525351484163-7529414342d8?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '3',
    name: 'Chowpoint Sulit Rice Meal',
    carinderiaName: 'Chowpoint',
    price: 89,
    rating: 4.8,
    reviewCount: 29,
    walkTime: '4 min walk · Dapitan cor. Rosarito',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '4',
    name: 'Hungarian Sausage + Rice',
    carinderiaName: "Tiger's Den",
    price: 49,
    rating: 4.5,
    reviewCount: 31,
    walkTime: '2 min walk · Dapitan St.',
    perk: 'Free service water',
    statusNote: 'Petsa de peligro pick',
    isReportedPrice: false,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '5',
    name: 'Chicken Poppers (12 pcs) + Rice',
    carinderiaName: "Tiger's Den",
    price: 69,
    rating: 4.6,
    reviewCount: 24,
    walkTime: '2 min walk · Dapitan St.',
    perk: 'Free service water',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1562967914-608f82629710?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '6',
    name: 'Beef Pares + Garlic Rice',
    carinderiaName: "Kuya Val's Pares",
    price: 65,
    rating: 4.7,
    reviewCount: 38,
    walkTime: '4 min walk · Lacson Ave.',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '7',
    name: 'Bicol Express + Rice',
    carinderiaName: "Chok's Eatery",
    price: 70,
    rating: 4.6,
    reviewCount: 19,
    walkTime: '5 min walk · P. Noval St.',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '8',
    name: 'Pork Sisig + Rice + Free Soup',
    carinderiaName: 'Mang Tootz Food House',
    price: 83,
    rating: 4.9,
    reviewCount: 52,
    walkTime: '4 min walk · 1104 J. Barlin St.',
    perk: 'Free soup',
    statusNote: 'Reported ₱88 · Under review',
    isReportedPrice: true,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '9',
    name: 'Banana Rhum-a (3 pcs)',
    carinderiaName: 'Mang Tootz Food House',
    price: 25,
    rating: 4.9,
    reviewCount: 48,
    walkTime: '4 min walk · 1104 J. Barlin St.',
    perk: 'Free service water',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: true,
    imageUrl:
        'https://images.unsplash.com/photo-1563245372-f21724e3856d?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '10',
    name: 'Porksilog + Free Extra Rice',
    carinderiaName: "Ilar's Tapsilogan",
    price: 100,
    rating: 4.6,
    reviewCount: 44,
    walkTime: '4 min walk · 976 Lacson Ave.',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1525351484163-7529414342d8?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '11',
    name: 'Ginisang Monggo + Rice',
    carinderiaName: "Janet's Carinderia",
    price: 65,
    rating: 4.6,
    reviewCount: 22,
    walkTime: '3 min walk · Dapitan St.',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: true,
    imageUrl:
        'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '12',
    name: 'Tortang Talong + Rice',
    carinderiaName: 'Carinderia ni Angelica',
    price: 60,
    rating: 4.7,
    reviewCount: 25,
    walkTime: '5 min walk · P. Noval St.',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: true,
    imageUrl:
        'https://images.unsplash.com/photo-1512058564366-18510be2db19?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '13',
    name: 'Chicken Adobo + Rice',
    carinderiaName: 'Carola Kitchenette',
    price: 73,
    rating: 4.5,
    reviewCount: 16,
    walkTime: '6 min walk · Carola St.',
    perk: 'Free service water',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1598515214211-89d3c73ae83b?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '14',
    name: 'Chicken Teriyaki Rice Bowl',
    carinderiaName: 'Hadouken',
    price: 49,
    rating: 4.7,
    reviewCount: 27,
    walkTime: '3 min walk · Dapitan St.',
    perk: 'Free service water',
    statusNote: 'Petsa de peligro pick',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1532550907401-a500c9a57435?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '15',
    name: 'Pinakbet + 1 Rice',
    carinderiaName: "M&M's Eatery",
    price: 50,
    rating: 4.4,
    reviewCount: 18,
    walkTime: '3 min walk · Asturias St.',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: true,
    imageUrl:
        'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '16',
    name: 'Half-Menudo + 1 Rice',
    carinderiaName: "Raprap's Eatery",
    price: 45,
    rating: 4.5,
    reviewCount: 21,
    walkTime: '4 min walk · Rosarito St.',
    perk: 'Free soup',
    statusNote: 'Petsa de peligro pick',
    isReportedPrice: false,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1547592180-85f173990554?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '17',
    name: '2 pcs Pork BBQ + Java Rice',
    carinderiaName: 'P. Campa Ihaw Lane',
    price: 60,
    rating: 4.6,
    reviewCount: 35,
    walkTime: '5 min walk · P. Campa St.',
    perk: 'Extra rice discount',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '18',
    name: 'Chopsuey + Rice',
    carinderiaName: 'Greens Canteen',
    price: 75,
    rating: 4.5,
    reviewCount: 20,
    walkTime: '3 min walk · Dapitan St.',
    perk: 'Free service water',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: true,
    imageUrl:
        'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '19',
    name: 'Breaded Chicken + Rice',
    carinderiaName: 'Mang Tootz Food House',
    price: 78,
    rating: 4.8,
    reviewCount: 39,
    walkTime: '4 min walk · 1104 J. Barlin St.',
    perk: 'Free soup',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1562967914-608f82629710?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '20',
    name: 'Lumpiang Shanghai (4 pcs) + Rice',
    carinderiaName: 'Lovelite',
    price: 75,
    rating: 4.7,
    reviewCount: 26,
    walkTime: '3 min walk · Asturias St.',
    perk: 'Free service water',
    statusNote: 'Verified student price',
    isReportedPrice: false,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1563245372-f21724e3856d?auto=format&fit=crop&w=900&q=80',
  ),
];
