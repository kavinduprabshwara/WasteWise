import 'package:flutter/foundation.dart';
import '../models/pickup_request.dart';

/// Session storage for milestone one. Firebase replaces this in a later step.
class PickupStore extends ChangeNotifier {
  PickupStore({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  final DateTime Function() _clock;
  final List<PickupRequest> _requests = [];
  int _sequence = 0;
  List<PickupRequest> get requests => List.unmodifiable(_requests.reversed);

  PickupRequest create({
    required Set<RecyclableMaterial> materials,
    required int bags,
    required String address,
    required DateTime preferredDate,
    String notes = '',
  }) {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(
      preferredDate.year,
      preferredDate.month,
      preferredDate.day,
    );
    if (materials.isEmpty) throw ArgumentError('Choose at least one material.');
    if (bags < 1 || bags > 10) {
      throw ArgumentError('Choose between 1 and 10 bags or boxes.');
    }
    if (address.trim().isEmpty) {
      throw ArgumentError('Enter your pickup address.');
    }
    if (date.isBefore(today) ||
        date.isAfter(today.add(const Duration(days: 90)))) {
      throw ArgumentError('Choose a date within the next 90 days.');
    }
    final request = PickupRequest(
      id: 'WW-${(++_sequence).toString().padLeft(4, '0')}',
      materials: materials,
      bags: bags,
      address: address.trim(),
      preferredDate: date,
      createdAt: now,
      notes: notes.trim(),
    );
    _requests.add(request);
    notifyListeners();
    return request;
  }
}
