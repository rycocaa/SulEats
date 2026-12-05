import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/carinderia.dart';
import '../models/food.dart';

class FoodService extends ChangeNotifier {
  FoodService._();
  static final FoodService instance = FoodService._();

  /// A scoped catalog backed by an injected stream, without Firebase startup.
  FoodService.fromFoodSnapshots(Stream<List<FoodItem>> snapshots) {
    _started = true;
    _foods.clear();
    _foodsLoading = true;
    _foodsSub = snapshots.listen(_replaceFoods, onError: _setFoodError);
  }

  final List<FoodItem> _foods = List<FoodItem>.from(sampleSulitFinds);
  final List<Carinderia> _carinderias = List<Carinderia>.from(
    sampleCarinderias,
  );

  StreamSubscription? _foodsSub;
  StreamSubscription? _carinderiasSub;

  bool _started = false;
  bool _foodsLoading = false;
  bool _eateriesLoading = false;
  String? _foodError;
  String? _eateryError;

  List<FoodItem> get foods => List.unmodifiable(_foods);
  List<Carinderia> get carinderias => List.unmodifiable(_carinderias);
  String? get error => _foodError ?? _eateryError;
  String? get foodError => _foodError;
  bool get foodsLoading => _foodsLoading;
  bool get catalogLoading => _foodsLoading || _eateriesLoading;
  bool get isLive => _started;

  FoodItem? findFoodById(String id) {
    for (final food in _foods) {
      if (food.id == id) return food;
    }
    return null;
  }

  List<FoodItem> foodsWithin(int budget) =>
      _foods.where((food) => food.price > 0 && food.price <= budget).toList();

  void _replaceFoods(Iterable<FoodItem> foods) {
    _foods
      ..clear()
      ..addAll(foods);
    _foodError = null;
    _foodsLoading = false;
    notifyListeners();
  }

  void _setFoodError(Object error) {
    _foods.clear();
    _foodError = error.toString();
    _foodsLoading = false;
    notifyListeners();
  }

  Carinderia? findCarinderiaById(String id) {
    for (final carinderia in _carinderias) {
      if (carinderia.id == id) return carinderia;
    }
    return null;
  }

  Carinderia? findCarinderiaByName(String name) {
    final target = Carinderia.normalizeName(name);
    if (target.isEmpty) return null;

    Carinderia? match;
    for (final carinderia in _carinderias) {
      if (Carinderia.normalizeName(carinderia.name) != target) continue;
      if (match != null) return null;
      match = carinderia;
    }
    return match;
  }

  void start() {
    if (_started) return;
    _started = true;
    _foods.clear();
    _carinderias.clear();
    _foodsLoading = true;
    _eateriesLoading = true;
    notifyListeners();

    final db = FirebaseFirestore.instance;

    _foodsSub = db.collection('foods').snapshots().listen((snap) {
      _replaceFoods(snap.docs.map((d) => FoodItem.fromMap(d.id, d.data())));
    }, onError: _setFoodError);

    _carinderiasSub = db
        .collection('carinderias')
        .snapshots()
        .listen(
          (snap) {
            _carinderias
              ..clear()
              ..addAll(
                snap.docs.map((d) => Carinderia.fromMap(d.id, d.data())),
              );
            _eateryError = null;
            _eateriesLoading = false;
            notifyListeners();
          },
          onError: (Object e) {
            _carinderias.clear();
            _eateryError = e.toString();
            _eateriesLoading = false;
            notifyListeners();
          },
        );
  }

  @override
  void dispose() {
    _foodsSub?.cancel();
    _carinderiasSub?.cancel();
    super.dispose();
  }
}
