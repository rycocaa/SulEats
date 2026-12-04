import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/carinderia.dart';
import '../models/food.dart';

class FoodService extends ChangeNotifier {
  FoodService._();
  static final FoodService instance = FoodService._();

  final List<FoodItem> _foods = List<FoodItem>.from(sampleSulitFinds);
  final List<Carinderia> _carinderias =
      List<Carinderia>.from(sampleCarinderias);

  StreamSubscription? _foodsSub;
  StreamSubscription? _carinderiasSub;

  bool _started = false;
  String? _error;

  List<FoodItem> get foods => List.unmodifiable(_foods);
  List<Carinderia> get carinderias => List.unmodifiable(_carinderias);
  String? get error => _error;

  void start() {
    if (_started) return;
    _started = true;

    final db = FirebaseFirestore.instance;

    _foodsSub = db.collection('foods').snapshots().listen((snap) {
      if (snap.docs.isEmpty) return;
      _foods
        ..clear()
        ..addAll(snap.docs.map((d) => FoodItem.fromMap(d.id, d.data())));
      _error = null;
      notifyListeners();
    }, onError: (Object e) {
      _error = e.toString();
      notifyListeners();
    });

    _carinderiasSub = db.collection('carinderias').snapshots().listen((snap) {
      if (snap.docs.isEmpty) return;
      _carinderias
        ..clear()
        ..addAll(snap.docs.map((d) => Carinderia.fromMap(d.id, d.data())));
      _error = null;
      notifyListeners();
    }, onError: (Object e) {
      _error = e.toString();
      notifyListeners();
    });
  }

  Future<void> seedSampleData() async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    for (final food in sampleSulitFinds) {
      batch.set(db.collection('foods').doc(food.id), food.toMap());
    }
    for (final place in sampleCarinderias) {
      batch.set(db.collection('carinderias').doc(place.id), place.toMap());
    }

    await batch.commit();
  }

  Future<void> addFoodFind({
    required String name,
    required String carinderiaName,
    required int price,
    required String area,
    required String perk,
    required bool hasPork,
    required bool isVegetarianFriendly,
    String? imageUrl,
  }) async {
    await FirebaseFirestore.instance.collection('foods').add({
      'name': name,
      'carinderiaName': carinderiaName,
      'price': price,
      'walkTime': 'Near $area',
      'perk': perk.isEmpty ? 'Budget meal' : perk,
      'hasPork': hasPork,
      'isVegetarianFriendly': isVegetarianFriendly,
      'rating': 5.0,
      'reviewCount': 1,
      'isReportedPrice': true,
      'statusNote': 'Community find · $area',
      'imageUrl': (imageUrl != null && imageUrl.trim().isNotEmpty)
          ? imageUrl.trim()
          : 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=800&q=80',
    });
  }

  Future<void> reportPriceUpdate({
    required String foodId,
    required int newPrice,
    required String reporterName,
  }) async {
    await FirebaseFirestore.instance.collection('foods').doc(foodId).update({
      'price': newPrice,
      'isReportedPrice': true,
      'statusNote': 'Price updated by $reporterName',
    });
  }

  @override
  void dispose() {
    _foodsSub?.cancel();
    _carinderiasSub?.cancel();
    super.dispose();
  }
}