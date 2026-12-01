
import 'food.dart';

class Carinderia {
  final String id;
  final String name;
  final double startingPrice;
  final double rating;
  final int reviewCount;
  final int walkingMinutes;
  final List<String> perks;

  const Carinderia({
    required this.id,
    required this.name,
    required this.startingPrice,
    required this.rating,
    required this.reviewCount,
    required this.walkingMinutes,
    required this.perks,
  });

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('’', "'")
        .trim();
  }

  List<FoodItem> get meals {
    return sampleSulitFinds.where((food) {
      return _normalize(food.carinderiaName) ==
          _normalize(name);
    }).toList();
  }
}

const List<Carinderia> sampleCarinderias = [
  Carinderia(
    id: 'green_place',
    name: 'Green Place',
    startingPrice: 75,
    rating: 4.0,
    reviewCount: 1,
    walkingMinutes: 4,
    perks: ['Free service water'],
  ),
  Carinderia(
    id: 'aling_nena',
    name: 'Aling Nena’s Eatery',
    startingPrice: 85,
    rating: 4.0,
    reviewCount: 1,
    walkingMinutes: 3,
    perks: ['Free soup', 'Free service water'],
  ),
  Carinderia(
    id: 'kusina_ni_ate',
    name: 'Kusina ni Ate',
    startingPrice: 75,
    rating: 5.0,
    reviewCount: 1,
    walkingMinutes: 5,
    perks: ['Free service water', 'Extra rice discount'],
  ),
];
