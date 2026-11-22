part of 'collection_repository.dart';

String automaticSlotId(String area, Timestamp date, [String? collectorId]) =>
    '${area}__${date.millisecondsSinceEpoch}${collectorId == null ? '' : '__$collectorId'}';

List<String> automaticCollectorOrder(
  Map<String, String> collectors,
  List<Map<String, dynamic>> plans,
) {
  final ids = collectors.keys.toList();
  int load(String id) => plans.where((p) => p['collectorId'] == id).length;
  ids.sort(
    (a, b) => load(a).compareTo(load(b)) != 0
        ? load(a).compareTo(load(b))
        : a.compareTo(b),
  );
  return ids;
}

extension AutomaticPlanning on CollectionRepository {
  CollectionReference<Map<String, dynamic>> get _roster =>
      db.collection('collectorRoster');
  CollectionReference<Map<String, dynamic>> get _plans =>
      db.collection('automaticPlans');

  Future<(Map<String, String>, List<Map<String, dynamic>>)> _planningInputs(
    Timestamp date,
  ) async {
    final roster = await _roster.get(const GetOptions(source: Source.server));
    final plans = await _plans
        .where('date', isGreaterThanOrEqualTo: date)
        .where(
          'date',
          isLessThanOrEqualTo: Timestamp.fromDate(
            date.toDate().add(const Duration(days: 3)),
          ),
        )
        .get(const GetOptions(source: Source.server));
    return (
      {
        for (final d in roster.docs)
          if (d.data()['active'] == true) d.id: d.data()['name'] as String,
      },
      plans.docs.map((d) => {...d.data(), 'slotId': d.id}).toList(),
    );
  }

  Future<Map<String, dynamic>?> _assignAutomatically(
    Transaction tx,
    UserProfile actor,
    String requestId,
    Map<String, dynamic> data,
    Map<String, String> collectors,
    List<Map<String, dynamic>> plans,
  ) async {
    if (collectors.isEmpty || (data['area'] as String).contains('/')) {
      return null;
    }
    var date = data['preferredDate'] as Timestamp;
    final matches =
        plans
            .where(
              (p) =>
                  p['area'] == data['area'] &&
                  collectors.containsKey(p['collectorId']),
            )
            .toList()
          ..sort(
            (a, b) =>
                (a['date'] as Timestamp).compareTo(b['date'] as Timestamp),
          );
    if (matches.isNotEmpty) date = matches.first['date'] as Timestamp;
    final today = DateTime.now();
    if (date.toDate().isBefore(DateTime(today.year, today.month, today.day))) {
      return null;
    }
    final candidates = automaticCollectorOrder(
      collectors,
      plans.where((p) => p['date'] == date).toList(),
    );
    var selectedId = candidates.first;
    var planRef = _plans.doc(
      matches.isNotEmpty
          ? matches.first['slotId'] as String
          : automaticSlotId(data['area'] as String, date),
    );
    var existing = await tx.get(planRef);
    if (existing.exists &&
        !collectors.containsKey(existing.data()!['collectorId'])) {
      planRef = _plans.doc(
        automaticSlotId(data['area'] as String, date, selectedId),
      );
      existing = await tx.get(planRef);
    }
    if (existing.exists) selectedId = existing.data()!['collectorId'] as String;
    final available = await tx.get(_roster.doc(selectedId));
    if (!available.exists || available.data()!['active'] != true) {
      throw const WorkflowFailure(
        'Collector availability changed. Please try again.',
      );
    }
    final name = existing.exists
        ? existing.data()!['collectorName'] as String
        : available.data()!['name'] as String;
    if (!existing.exists) {
      tx.set(trips.doc(planRef.id), {
        'name': 'Auto · ${data['area']} · ${dateLabelForPlan(date.toDate())}',
        'area': data['area'],
        'date': date,
        'collectorId': selectedId,
        'collectorName': name,
        'createdBy': actor.id,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.set(planRef, {
        'area': data['area'],
        'date': date,
        'collectorId': selectedId,
        'collectorName': name,
        'firstRequestId': requestId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return {
      'status': 'scheduled',
      'tripId': planRef.id,
      'collectorId': selectedId,
      'collectorName': name,
      'confirmedDate': date,
      'missedReason': '',
    };
  }

  Future<String> createPlannedRequest(
    UserProfile user,
    Map<String, dynamic> data,
  ) async {
    final (collectors, plans) = await _planningInputs(
      data['preferredDate'] as Timestamp,
    );
    final ref = requests.doc();
    final eventRef = ref.collection('events').doc();
    await db.runTransaction((tx) async {
      final assignment = await _assignAutomatically(
        tx,
        user,
        ref.id,
        data,
        collectors,
        plans,
      );
      final status = assignment == null ? 'requested' : 'scheduled';
      tx.set(ref, {
        ...data,
        'residentId': user.id,
        'residentName': user.name,
        'phone': user.phone,
        'status': status,
        'confirmedDate': null,
        'collectorId': null,
        'collectorName': null,
        'tripId': null,
        'missedReason': '',
        'collectedAt': null,
        'receivedAt': null,
        'weights': {'plastic': 0.0, 'paper': 0.0, 'cardboard': 0.0},
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastEventId': eventRef.id,
        ...?assignment,
      });
      tx.set(
        eventRef,
        _event(
          user,
          status,
          assignment == null
              ? 'Pickup request submitted; waiting for an available collector.'
              : 'Request submitted and automatically grouped by area/date with ${assignment['collectorName']}.',
        ),
      );
    });
    return ref.id;
  }

  Future<int> _prepareAutomaticPlanning(UserProfile actor) async {
    if (actor.role != UserRole.coordinator) return 0;
    final people = await loadPeople();
    final published = await _roster.get(
      const GetOptions(source: Source.server),
    );
    final collectors = {
      for (final p in people)
        if (p.role == UserRole.collector) p.id: p.name,
    };
    final batch = db.batch();
    for (final entry in collectors.entries) {
      batch.set(_roster.doc(entry.key), {
        'name': entry.value,
        'active': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    for (final old in published.docs) {
      if (!collectors.containsKey(old.id)) batch.delete(old.reference);
    }
    await batch.commit();
    return scheduleWaitingRequests(actor);
  }

  Future<int> scheduleWaitingRequests(UserProfile actor) async {
    if (actor.role != UserRole.coordinator) return 0;
    final pending = await requests
        .where('status', isEqualTo: 'requested')
        .get(const GetOptions(source: Source.server));
    var scheduled = 0;
    for (final item in pending.docs) {
      final (collectors, plans) = await _planningInputs(
        item.data()['preferredDate'] as Timestamp,
      );
      if (collectors.isEmpty) break;
      final event = item.reference.collection('events').doc();
      final changed = await db.runTransaction((tx) async {
        final fresh = await tx.get(item.reference);
        if (!fresh.exists || fresh.data()!['status'] != 'requested') {
          return false;
        }
        final assignment = await _assignAutomatically(
          tx,
          actor,
          item.id,
          fresh.data()!,
          collectors,
          plans,
        );
        if (assignment == null) return false;
        tx.update(item.reference, {
          ...assignment,
          'updatedAt': FieldValue.serverTimestamp(),
          'lastEventId': event.id,
        });
        tx.set(
          event,
          _event(
            actor,
            'scheduled',
            'Automatically grouped by area/date with ${assignment['collectorName']}.',
          ),
        );
        return true;
      });
      if (changed) scheduled++;
    }
    return scheduled;
  }
}

String dateLabelForPlan(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
