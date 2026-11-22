import 'package:flutter/material.dart';

enum RecyclableMaterial {
  plastic(
    'Plastic',
    'Clean, empty bottles',
    Icons.water_drop_outlined,
    Color(0xFFE0EDF4),
  ),
  paper(
    'Paper',
    'Dry paper & newspapers',
    Icons.article_outlined,
    Color(0xFFE5EEDD),
  ),
  cardboard(
    'Cardboard',
    'Flattened, dry boxes',
    Icons.inventory_2_outlined,
    Color(0xFFF4E9D6),
  );

  const RecyclableMaterial(this.label, this.hint, this.icon, this.color);
  final String label;
  final String hint;
  final IconData icon;
  final Color color;
}

enum PickupStatus {
  requested('Requested'),
  scheduled('Scheduled'),
  collected('Collected'),
  received('Received');

  const PickupStatus(this.label);
  final String label;
}

class PickupRequest {
  PickupRequest({
    required this.id,
    required Set<RecyclableMaterial> materials,
    required this.bags,
    required this.address,
    required this.preferredDate,
    required this.createdAt,
    this.notes = '',
    this.status = PickupStatus.requested,
  }) : materials = Set.unmodifiable(materials);
  final String id;
  final Set<RecyclableMaterial> materials;
  final int bags;
  final String address;
  final DateTime preferredDate;
  final DateTime createdAt;
  final String notes;
  final PickupStatus status;
  String get materialLabel => materials.map((m) => m.label).join(', ');
}

String displayDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
