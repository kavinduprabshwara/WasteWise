import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/collection.dart';
import '../services/resident_auth.dart';
part 'automatic_planning.dart';

class CollectionRepository {
  CollectionRepository({required this.account, FirebaseFirestore? firestore})
    : db = firestore ?? FirebaseFirestore.instance;
  final ResidentAccount account;
  final FirebaseFirestore db;
  CollectionReference<Map<String, dynamic>> get profiles =>
      db.collection('profiles');
  CollectionReference<Map<String, dynamic>> get requests =>
      db.collection('requests');
  CollectionReference<Map<String, dynamic>> get trips => db.collection('trips');

  Stream<UserProfile?> watchProfile() => profiles
      .doc(account.id)
      .snapshots(includeMetadataChanges: true)
      .where((doc) => !doc.metadata.hasPendingWrites)
      .map((doc) => doc.exists ? UserProfile(doc.id, doc.data()!) : null);

  Future<void> saveProfile(
    Map<String, dynamic> fields, {
    required bool create,
  }) async {
    final clean = {...fields, 'updatedAt': FieldValue.serverTimestamp()}
      ..remove('role');
    if (create) {
      await profiles.doc(account.id).set({
        ...clean,
        'email': account.email,
        'role': 'resident',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await profiles.doc(account.id).update(clean);
    }
  }

  /// A separate Auth instance creates staff without signing out the coordinator.
  Future<void> createStaffAccount(
    UserProfile coordinator, {
    required String name,
    required String email,
    required String phone,
    required String temporaryPassword,
    required UserRole role,
  }) async {
    if (coordinator.id != account.id ||
        coordinator.role != UserRole.coordinator ||
        ![UserRole.collector, UserRole.centre].contains(role)) {
      throw const WorkflowFailure(
        'Only the coordinator can create collector or centre accounts.',
      );
    }
    final secondary = await Firebase.initializeApp(
      name: 'staff-setup-${DateTime.now().microsecondsSinceEpoch}',
      options: Firebase.app().options,
    );
    final staffAuth = FirebaseAuth.instanceFor(app: secondary);
    User? created;
    try {
      final credential = await staffAuth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: temporaryPassword,
      );
      created = credential.user!;
      final staffBatch = db.batch();
      staffBatch.set(profiles.doc(created.uid), {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
        'address': '',
        'area': coordinator.area,
        'latitude': null,
        'longitude': null,
        'role': role.name,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (role == UserRole.collector) {
        staffBatch.set(_roster.doc(created.uid), {
          'name': name.trim(),
          'active': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await staffBatch.commit();
    } catch (error) {
      // Avoid leaving an unusable staff sign-in if its profile could not be saved.
      if (created != null) {
        try {
          await created.delete();
        } catch (_) {
          /* A later admin retry may be needed if offline. */
        }
      }
      if (error is FirebaseAuthException) {
        throw WorkflowFailure(
          error.code == 'email-already-in-use'
              ? 'This email already has an account. Find that known staff member in Team to manage their access.'
              : authErrorMessage(error.code),
        );
      }
      rethrow;
    } finally {
      try {
        await staffAuth.signOut();
      } finally {
        await secondary.delete();
      }
    }
    if (role == UserRole.collector) {
      try {
        await scheduleWaitingRequests(coordinator);
      } catch (_) {
        // The staff account is saved; waiting requests retry at coordinator sign-in.
      }
    }
  }

  // Selection dialogs need a complete server result, not the first cached snapshot.
  Future<List<UserProfile>> loadPeople() async {
    final result = await profiles.get(const GetOptions(source: Source.server));
    return result.docs.map((doc) => UserProfile(doc.id, doc.data())).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<List<PickupTrip>> loadTrips(UserProfile user) async {
    Query<Map<String, dynamic>> query = trips;
    if (user.role == UserRole.collector) {
      query = query.where('collectorId', isEqualTo: user.id);
    }
    final result = await query.get(const GetOptions(source: Source.server));
    return result.docs.map((doc) => PickupTrip(doc.id, doc.data())).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Stream<List<UserProfile>> watchPeople() => profiles.snapshots().map(
    (s) =>
        s.docs.map((d) => UserProfile(d.id, d.data())).toList()
          ..sort((a, b) => a.name.compareTo(b.name)),
  );

  Stream<List<CollectionRequest>> watchRequests(UserProfile user) {
    Query<Map<String, dynamic>> query = requests;
    switch (user.role) {
      case UserRole.resident:
        query = query.where('residentId', isEqualTo: user.id);
      case UserRole.collector:
        query = query.where('collectorId', isEqualTo: user.id);
      case UserRole.centre:
        query = query.where('status', whereIn: ['collected', 'received']);
      case UserRole.coordinator:
        break;
    }
    return query.snapshots().map(
      (s) =>
          s.docs.map((d) => CollectionRequest(d.id, d.data())).toList()..sort(
            (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
              a.createdAt ?? DateTime(2000),
            ),
          ),
    );
  }

  Stream<CollectionRequest?> watchRequest(String id) => requests
      .doc(id)
      .snapshots()
      .map((s) => s.exists ? CollectionRequest(s.id, s.data()!) : null);
  Stream<List<PickupTrip>> watchTrips(UserProfile user) {
    Query<Map<String, dynamic>> query = trips;
    if (user.role == UserRole.collector) {
      query = query.where('collectorId', isEqualTo: user.id);
    }
    return query.snapshots().map(
      (s) =>
          s.docs.map((d) => PickupTrip(d.id, d.data())).toList()
            ..sort((a, b) => b.date.compareTo(a.date)),
    );
  }

  Stream<List<Map<String, dynamic>>> watchEvents(String id) => requests
      .doc(id)
      .collection('events')
      .orderBy('at')
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()).toList());

  Map<String, dynamic> _event(UserProfile actor, String status, String note) =>
      {
        'actorId': actor.id,
        'actorName': actor.name,
        'role': actor.role.name,
        'status': status,
        'note': note,
        'at': FieldValue.serverTimestamp(),
      };

  Future<String> createRequest(
    UserProfile user,
    Map<String, dynamic> data,
  ) async {
    validateRequestInput(data);
    return createPlannedRequest(user, data);
  }

  Future<void> createTrip({
    required UserProfile coordinator,
    required UserProfile collector,
    required String name,
    required String area,
    required DateTime date,
  }) async {
    if (collector.role != UserRole.collector) {
      throw const WorkflowFailure('Choose an active collector account.');
    }
    final normalizedArea = area.trim().toLowerCase();
    final timestamp = Timestamp.fromDate(date);
    final ref = trips.doc(
      automaticSlotId(normalizedArea, timestamp, collector.id),
    );
    if ((await ref.get(const GetOptions(source: Source.server))).exists) {
      throw const WorkflowFailure(
        'A trip for this area, date and collector already exists. Open it in Trips.',
      );
    }
    await _roster.doc(collector.id).set({
      'name': collector.name,
      'active': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final batch = db.batch();
    batch.set(ref, {
      'name': name.trim(),
      'area': normalizedArea,
      'date': timestamp,
      'collectorId': collector.id,
      'collectorName': collector.name,
      'createdBy': coordinator.id,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(_plans.doc(ref.id), {
      'area': normalizedArea,
      'date': timestamp,
      'collectorId': collector.id,
      'collectorName': collector.name,
      'firstRequestId': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> schedule(
    UserProfile actor,
    String requestId,
    PickupTrip trip,
  ) async {
    final ref = requests.doc(requestId);
    final event = ref.collection('events').doc();
    await db.runTransaction((transaction) async {
      final request = await transaction.get(ref);
      final currentTrip = await transaction.get(trips.doc(trip.id));
      if (!request.exists || !currentTrip.exists) {
        throw const WorkflowFailure(
          'The request or trip is no longer available.',
        );
      }
      final data = request.data()!;
      final selected = PickupTrip(currentTrip.id, currentTrip.data()!);
      if (!['requested', 'missed', 'scheduled'].contains(data['status'])) {
        throw const WorkflowFailure('Only open requests can be scheduled.');
      }
      if (data['area'] != selected.area) {
        throw const WorkflowFailure(
          'Choose a trip in the same area as this request.',
        );
      }
      transaction.update(ref, {
        'status': 'scheduled',
        'tripId': selected.id,
        'collectorId': selected.collectorId,
        'collectorName': selected.collectorName,
        'confirmedDate': Timestamp.fromDate(selected.date),
        'missedReason': '',
        'updatedAt': FieldValue.serverTimestamp(),
        'lastEventId': event.id,
      });
      transaction.set(
        event,
        _event(
          actor,
          'scheduled',
          'Assigned to ${selected.name} with ${selected.collectorName}.',
        ),
      );
    });
  }

  Future<void> recordPickup(
    UserProfile actor,
    String requestId, {
    required bool collected,
    String reason = '',
  }) async {
    if (!collected && reason.trim().isEmpty) {
      throw const WorkflowFailure('Enter a reason for the missed pickup.');
    }
    final ref = requests.doc(requestId);
    final event = ref.collection('events').doc();
    await db.runTransaction((transaction) async {
      final request = await transaction.get(ref);
      final data = request.data();
      if (data == null ||
          data['status'] != 'scheduled' ||
          data['collectorId'] != actor.id) {
        throw const WorkflowFailure(
          'This pickup is no longer scheduled for your account. Refresh and try again.',
        );
      }
      final status = collected ? 'collected' : 'missed';
      transaction.update(ref, {
        'status': status,
        'missedReason': collected ? '' : reason.trim(),
        'collectedAt': collected ? FieldValue.serverTimestamp() : null,
        'updatedAt': FieldValue.serverTimestamp(),
        'lastEventId': event.id,
      });
      transaction.set(
        event,
        _event(
          actor,
          status,
          collected ? 'Recyclables collected.' : reason.trim(),
        ),
      );
    });
  }

  Future<void> receive(
    UserProfile actor,
    String requestId,
    Map<String, double> weights,
  ) async {
    if (weights.values.any((w) => !w.isFinite || w < 0 || w > 10000) ||
        weights.values.fold(0.0, (a, b) => a + b) <= 0) {
      throw const WorkflowFailure(
        'Enter a positive measured weight. Each material must be between 0 and 10,000 kg.',
      );
    }
    final ref = requests.doc(requestId);
    final receipt = db.collection('receipts').doc(requestId);
    final event = ref.collection('events').doc();
    await db.runTransaction((transaction) async {
      final request = await transaction.get(ref);
      final previousReceipt = await transaction.get(receipt);
      final data = request.data();
      if (data == null ||
          data['status'] != 'collected' ||
          previousReceipt.exists) {
        throw const WorkflowFailure(
          'This request is not awaiting receipt, or it was already received.',
        );
      }
      final materials = List<String>.from(data['materials']);
      if (weights.entries.any(
        (e) => !materials.contains(e.key) && e.value > 0,
      )) {
        throw const WorkflowFailure(
          'Record weights only for the requested materials.',
        );
      }
      transaction.update(ref, {
        'status': 'received',
        'weights': weights,
        'receivedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastEventId': event.id,
      });
      transaction.set(receipt, {
        'requestId': requestId,
        'residentId': data['residentId'],
        'area': data['area'],
        'weights': weights,
        'receivedBy': actor.id,
        'receivedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(
        event,
        _event(
          actor,
          'received',
          'Centre receipt recorded: ${weights.values.fold(0.0, (a, b) => a + b).toStringAsFixed(2)} kg.',
        ),
      );
    });
  }

  Future<int> prepareAutomaticPlanning(UserProfile actor) =>
      _prepareAutomaticPlanning(actor);

  Future<void> changeRole(UserProfile user, UserRole role) async {
    final batch = db.batch();
    batch.update(profiles.doc(user.id), {
      'role': role.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (role == UserRole.collector) {
      batch.set(_roster.doc(user.id), {
        'name': user.name,
        'active': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.delete(_roster.doc(user.id));
    }
    await batch.commit();
  }
}
