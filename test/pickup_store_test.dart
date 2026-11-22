import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/data/pickup_store.dart';
import 'package:wastewise/models/pickup_request.dart';

void main() {
  final today = DateTime(2026, 11, 10);
  late PickupStore store;
  setUp(() => store = PickupStore(clock: () => today));
  tearDown(() => store.dispose());

  test(
    'request dates remain preferences and new requests start as requested',
    () {
      final request = store.create(
        materials: {RecyclableMaterial.paper},
        bags: 2,
        address: '  12 Garden Road  ',
        preferredDate: today.add(const Duration(days: 1)),
      );
      expect(request.status, PickupStatus.requested);
      expect(request.address, '12 Garden Road');
      final second = store.create(
        materials: {RecyclableMaterial.cardboard},
        bags: 1,
        address: '12 Garden Road',
        preferredDate: today,
      );
      expect(store.requests.first.id, second.id);
      expect(second.id, isNot(request.id));
    },
  );

  test('invalid requests do not enter the collection queue', () {
    expect(
      () => store.create(
        materials: {},
        bags: 1,
        address: '12 Garden Road',
        preferredDate: today,
      ),
      throwsArgumentError,
    );
    expect(
      () => store.create(
        materials: {RecyclableMaterial.paper},
        bags: 1,
        address: ' ',
        preferredDate: today,
      ),
      throwsArgumentError,
    );
    expect(
      () => store.create(
        materials: {RecyclableMaterial.paper},
        bags: 1,
        address: '12 Garden Road',
        preferredDate: today.subtract(const Duration(days: 1)),
      ),
      throwsArgumentError,
    );
    expect(
      () => store.create(
        materials: {RecyclableMaterial.paper},
        bags: 1,
        address: '12 Garden Road',
        preferredDate: today.add(const Duration(days: 91)),
      ),
      throwsArgumentError,
    );
    expect(
      () => store.create(
        materials: {RecyclableMaterial.paper},
        bags: 11,
        address: '12 Garden Road',
        preferredDate: today,
      ),
      throwsArgumentError,
    );
    expect(store.requests, isEmpty);
  });

  test('callers cannot alter a saved request by mutating the input set', () {
    final materials = {RecyclableMaterial.paper};
    final request = store.create(
      materials: materials,
      bags: 1,
      address: '12 Garden Road',
      preferredDate: today,
    );
    materials.clear();
    expect(request.materials, {RecyclableMaterial.paper});
  });
}
