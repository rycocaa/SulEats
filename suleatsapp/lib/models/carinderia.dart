import '../services/food_service.dart';
import 'food.dart';

class Carinderia {
  final String id;
  final String name;
  final double _listedStartingPrice;
  final double rating;
  final int reviewCount;
  final int walkingMinutes;
  final List<String> perks;
  final String? address;
  final String? directionsUrl;
  final String? imageUrl;

  const Carinderia({
    required this.id,
    required this.name,
    required double startingPrice,
    required this.rating,
    required this.reviewCount,
    required this.walkingMinutes,
    required this.perks,
    this.address,
    this.directionsUrl,
    this.imageUrl,
  }) : _listedStartingPrice = startingPrice;

  static const Map<String, String> _localAssetById = {
    'carinderia_ni_angelica': 'assets/images/Carinderia ni Angelica.png',
    'carola_kitchenette': 'assets/images/Carola Kitchenette.png',
    'chowpoint': 'assets/images/Chowpoint.jfif',
    'hadouken': 'assets/images/Hadouken.png',
    'ilars_tapsilogan': "assets/images/Ilar's Tapsilogan.png",
    'j_allens': "assets/images/J. Allen's Carinderia.png",
    'janets_carinderia': "assets/images/Janet's Carinderia.png",
    'lovelite': 'assets/images/Lovelite.png',
    'mms_eatery': 'assets/images/M&M Eatery.png',
    'mang_tootz': 'assets/images/Mang Tootz Food House.png',
    'pcampa_ihaw': 'assets/images/P. Campa Ihaw Lane.jpg',
    'rapraps_eatery': "assets/images/Raprap's Eatery.png",
    'tigers_den': "assets/images/Tiger's Den.jpg",
  };

  static const Map<String, String> _localAssetByName = {
    'carinderia ni angelica': 'assets/images/Carinderia ni Angelica.png',
    'carola kitchenette': 'assets/images/Carola Kitchenette.png',
    'chowpoint': 'assets/images/Chowpoint.jfif',
    'hadouken': 'assets/images/Hadouken.png',
    "ilar's tapsilogan": "assets/images/Ilar's Tapsilogan.png",
    "j. allen's carinderia": "assets/images/J. Allen's Carinderia.png",
    "janet's carinderia": "assets/images/Janet's Carinderia.png",
    'lovelite': 'assets/images/Lovelite.png',
    "m&m's eatery": 'assets/images/M&M Eatery.png',
    'm&m eatery': 'assets/images/M&M Eatery.png',
    'mang tootz food house': 'assets/images/Mang Tootz Food House.png',
    'p. campa ihaw lane': 'assets/images/P. Campa Ihaw Lane.jpg',
    "raprap's eatery": "assets/images/Raprap's Eatery.png",
    "tiger's den": "assets/images/Tiger's Den.jpg",
  };

  static String? localAssetFor({String? id, String? name}) {
    if (id != null && id.trim().isNotEmpty) {
      final byId = _localAssetById[id.trim()];
      if (byId != null) return byId;
    }
    if (name != null && name.trim().isNotEmpty) {
      final byName = _localAssetByName[normalizeName(name)];
      if (byName != null) return byName;
    }
    return null;
  }

  /// Uses Firestore `imageUrl` if set; otherwise falls back to `assets/images/`.
  String? get resolvedImage {
    final remote = imageUrl?.trim();
    if (remote != null && remote.isNotEmpty) return remote;
    return localAssetFor(id: id, name: name);
  }

  factory Carinderia.fromMap(String id, Map<String, dynamic> m) {
    final rawPerks = (m['perks'] as List<dynamic>?) ?? const [];
    final rawImage = m['imageUrl'] ?? m['photoUrl'] ?? m['image'];
    return Carinderia(
      id: id,
      name: (m['name'] ?? '') as String,
      startingPrice: (m['startingPrice'] as num?)?.toDouble() ?? 0,
      rating: (m['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (m['reviewCount'] as num?)?.toInt() ?? 0,
      walkingMinutes: (m['walkingMinutes'] as num?)?.toInt() ?? 0,
      perks: rawPerks.map((e) => e.toString()).toList(),
      address: m['address'] is String ? (m['address'] as String).trim() : null,
      directionsUrl: m['directionsUrl'] is String
          ? m['directionsUrl'] as String
          : null,
      imageUrl: rawImage is String && rawImage.trim().isNotEmpty
          ? rawImage.trim()
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'startingPrice': _listedStartingPrice,
    'rating': rating,
    'reviewCount': reviewCount,
    'walkingMinutes': walkingMinutes,
    'perks': perks,
    if (address != null) 'address': address,
    if (directionsUrl != null) 'directionsUrl': directionsUrl,
    if (imageUrl != null) 'imageUrl': imageUrl,
  };

  static String normalizeName(String value) {
    return value
        .toLowerCase()
        .replaceAll('â€™', "'")
        .replaceAll('’', "'")
        .trim();
  }

  List<FoodItem> get meals {
    final catalog = FoodService.instance;
    return menuFrom(
      catalog.foods,
      allowLegacyName: catalog.findCarinderiaByName(name)?.id == id,
    );
  }

  List<FoodItem> menuFrom(
    Iterable<FoodItem> foods, {
    required bool allowLegacyName,
  }) {
    return foods.where((food) {
      return food.carinderiaId == id ||
          (food.carinderiaId == null &&
              allowLegacyName &&
              normalizeName(food.carinderiaName) == normalizeName(name));
    }).toList();
  }

  double get startingPrice => startingPriceFor(meals);

  double startingPriceFor(Iterable<FoodItem> availableMeals) {
    final available = availableMeals.where((meal) => meal.price > 0);
    if (available.isEmpty) return _listedStartingPrice;
    return available
        .map((meal) => meal.price)
        .reduce((a, b) => a < b ? a : b)
        .toDouble();
  }
}

const sampleCarinderias = [
  Carinderia(
    id: 'j_allens',
    name: "J. Allen's Carinderia",
    startingPrice: 65,
    rating: 4.8,
    reviewCount: 34,
    walkingMinutes: 4,
    perks: ['Free soup', 'Free service water'],
  ),
  Carinderia(
    id: 'lovelite',
    name: 'Lovelite',
    startingPrice: 75,
    rating: 4.7,
    reviewCount: 41,
    walkingMinutes: 3,
    perks: ['Free soup', 'Free service water'],
  ),
  Carinderia(
    id: 'chowpoint',
    name: 'Chowpoint',
    startingPrice: 89,
    rating: 4.8,
    reviewCount: 29,
    walkingMinutes: 4,
    perks: ['Free soup', 'Extra rice discount'],
  ),
  Carinderia(
    id: 'janets_carinderia',
    name: "Janet's Carinderia",
    startingPrice: 65,
    rating: 4.6,
    reviewCount: 22,
    walkingMinutes: 3,
    perks: ['Free soup', 'Free service water'],
  ),
  Carinderia(
    id: 'kuya_vals_pares',
    name: "Kuya Val's Pares",
    startingPrice: 65,
    rating: 4.7,
    reviewCount: 38,
    walkingMinutes: 4,
    perks: ['Free soup', 'Free service water'],
  ),
  Carinderia(
    id: 'choks_eatery',
    name: "Chok's Eatery",
    startingPrice: 70,
    rating: 4.6,
    reviewCount: 19,
    walkingMinutes: 5,
    perks: ['Free soup'],
  ),
  Carinderia(
    id: 'carinderia_ni_angelica',
    name: 'Carinderia ni Angelica',
    startingPrice: 60,
    rating: 4.7,
    reviewCount: 25,
    walkingMinutes: 5,
    perks: ['Free soup', 'Free service water'],
  ),
  Carinderia(
    id: 'tigers_den',
    name: "Tiger's Den",
    startingPrice: 49,
    rating: 4.5,
    reviewCount: 31,
    walkingMinutes: 2,
    perks: ['Free service water'],
  ),
  Carinderia(
    id: 'mang_tootz',
    name: 'Mang Tootz Food House',
    startingPrice: 75,
    rating: 4.9,
    reviewCount: 52,
    walkingMinutes: 4,
    perks: ['Free soup', 'Free service water'],
  ),
  Carinderia(
    id: 'carola_kitchenette',
    name: 'Carola Kitchenette',
    startingPrice: 73,
    rating: 4.5,
    reviewCount: 16,
    walkingMinutes: 6,
    perks: ['Free service water'],
  ),
  Carinderia(
    id: 'ilars_tapsilogan',
    name: "Ilar's Tapsilogan",
    startingPrice: 100,
    rating: 4.6,
    reviewCount: 44,
    walkingMinutes: 4,
    perks: ['Free soup'],
  ),
  Carinderia(
    id: 'hadouken',
    name: 'Hadouken',
    startingPrice: 49,
    rating: 4.7,
    reviewCount: 27,
    walkingMinutes: 3,
    perks: ['Free service water'],
  ),
  Carinderia(
    id: 'mms_eatery',
    name: "M&M's Eatery",
    startingPrice: 50,
    rating: 4.4,
    reviewCount: 18,
    walkingMinutes: 3,
    perks: ['Free soup', 'Free service water'],
  ),
  Carinderia(
    id: 'rapraps_eatery',
    name: "Raprap's Eatery",
    startingPrice: 45,
    rating: 4.5,
    reviewCount: 21,
    walkingMinutes: 4,
    perks: ['Free soup', 'Free service water'],
  ),
  Carinderia(
    id: 'pcampa_ihaw',
    name: 'P. Campa Ihaw Lane',
    startingPrice: 60,
    rating: 4.6,
    reviewCount: 35,
    walkingMinutes: 5,
    perks: ['Extra rice discount'],
  ),
  Carinderia(
    id: 'greens_canteen',
    name: 'Greens Canteen',
    startingPrice: 75,
    rating: 4.5,
    reviewCount: 20,
    walkingMinutes: 3,
    perks: ['Free service water'],
  ),
];