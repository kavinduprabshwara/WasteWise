import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/data/collection_repository.dart';

void main() {
  test('area and date generate a stable shared slot including spaces', () {
    final date = Timestamp.fromDate(DateTime(2026, 11, 23));
    expect(
      automaticSlotId('richmond hill', date),
      'richmond hill__${date.millisecondsSinceEpoch}',
    );
    expect(
      automaticSlotId('fort', date),
      isNot(automaticSlotId('richmond hill', date)),
    );
    expect(
      automaticSlotId('fort', date, 'new-collector'),
      endsWith('__new-collector'),
    );
  });
  test(
    'default collector uses the fewest area trips with a stable tie break',
    () {
      const collectors = {
        'b': 'Collector B',
        'a': 'Collector A',
        'c': 'Collector C',
      };
      expect(automaticCollectorOrder(collectors, []), ['a', 'b', 'c']);
      expect(
        automaticCollectorOrder(collectors, [
          {'collectorId': 'a'},
          {'collectorId': 'a'},
          {'collectorId': 'b'},
        ]),
        ['c', 'b', 'a'],
      );
    },
  );
}
