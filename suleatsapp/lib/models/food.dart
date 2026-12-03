class FoodItem {
  final String id;
  final String name;
  final String carinderiaName;
  final int price;
  final double rating;
  final int reviewCount;
  final String walkTime;
  final String perk;
  final String statusNote;
  final bool isReportedPrice;
  final bool hasPork;
  final bool isVegetarianFriendly;
  final String imageUrl;

  const FoodItem({
    required this.id,
    required this.name,
    required this.carinderiaName,
    required this.price,
    required this.rating,
    required this.reviewCount,
    required this.walkTime,
    required this.perk,
    required this.statusNote,
    this.isReportedPrice = false,
    required this.hasPork,
    required this.isVegetarianFriendly,
    required this.imageUrl,
  });
}

const List<FoodItem> sampleSulitFinds = [
  FoodItem(
    id: '1',
    name: 'Sisig with Rice',
    carinderiaName: 'Green Place',
    price: 75,
    rating: 4.0,
    reviewCount: 1,
    walkTime: '4 min walk',
    perk: 'Free water',
    statusNote: 'Reported ₱80 · Under review',
    isReportedPrice: true,
    hasPork: true,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '2',
    name: 'Tortang Talong + Rice',
    carinderiaName: 'Kusina ni Ate',
    price: 75,
    rating: 5.0,
    reviewCount: 1,
    walkTime: '5 min walk',
    perk: 'Free water',
    statusNote: 'Sample price · check before visiting',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: true,
    imageUrl:
        'https://images.unsplash.com/photo-1512058564366-18510be2db19?auto=format&fit=crop&w=900&q=80',
  ),
  FoodItem(
    id: '3',
    name: 'Chicken Adobo + Rice',
    carinderiaName: "Aling Nena's Eatery",
    price: 85,
    rating: 4.0,
    reviewCount: 1,
    walkTime: '3 min walk',
    perk: 'Free water',
    statusNote: 'Sample price · check before visiting',
    isReportedPrice: false,
    hasPork: false,
    isVegetarianFriendly: false,
    imageUrl:
        'https://images.unsplash.com/photo-1598515214211-89d3c73ae83b?auto=format&fit=crop&w=900&q=80',
  ),
];