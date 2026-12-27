import 'package:flutter/foundation.dart';

import 'package:smart_kitchen_alarm/data/repositories/cooking_repository.dart';
import 'package:smart_kitchen_alarm/domain/models/cooking_session.dart';

class SessionDetailViewModel extends ChangeNotifier {
  SessionDetailViewModel({
    required this.sessionId,
    required CookingRepository cookingRepository,
  }) : _cookingRepo = cookingRepository {
    _cookingRepo.addListener(_onRepoChanged);
  }

  final String sessionId;
  final CookingRepository _cookingRepo;

  CookingSession? get session => _cookingRepo.findById(sessionId);

  void _onRepoChanged() {
    notifyListeners();
  }

  Future<void> pause() => _cookingRepo.pauseSession(sessionId);
  Future<void> resume() => _cookingRepo.resumeSession(sessionId);
  Future<void> adjustMinutes(int deltaMinutes) =>
      _cookingRepo.adjustRemainingTime(sessionId, deltaMinutes * 60);
  Future<void> acknowledge() => _cookingRepo.acknowledgeSession(sessionId);
  Future<void> snooze2Min() =>
      _cookingRepo.snoozeSession(sessionId, const Duration(minutes: 2));
  Future<void> cancel() => _cookingRepo.cancelSession(sessionId);

  @override
  void dispose() {
    _cookingRepo.removeListener(_onRepoChanged);
    super.dispose();
  }
}
