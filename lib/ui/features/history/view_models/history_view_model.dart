import 'package:flutter/foundation.dart';

import 'package:smart_kitchen_alarm/data/repositories/cooking_repository.dart';
import 'package:smart_kitchen_alarm/domain/models/cooking_session.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel({required CookingRepository cookingRepository})
      : _cookingRepo = cookingRepository;

  final CookingRepository _cookingRepo;

  List<CookingSession> _items = [];
  List<CookingSession> get items => _items;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _items = await _cookingRepo.getHistory();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteItem(String id) async {
    await _cookingRepo.deleteHistoryItem(id);
    _items = _items.where((e) => e.id != id).toList();
    notifyListeners();
  }

  Future<void> clearAll() async {
    await _cookingRepo.clearHistory();
    _items = [];
    notifyListeners();
  }
}
