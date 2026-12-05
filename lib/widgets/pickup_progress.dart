import 'package:flutter/material.dart';
import '../models/collection.dart';
import 'cloud_widgets.dart';
import 'common.dart';

class PickupProgress extends StatelessWidget {
  const PickupProgress({super.key, required this.request});
  final CollectionRequest request;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = switch (request.status) {
      'scheduled' || 'missed' => 1,
      'collected' => 2,
      'received' => 3,
      _ => 0,
    };
    final missed = request.status == 'missed';
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final steps = [
      ('Request saved', dateLabel(request.createdAt)),
      (
        missed ? 'Missed pickup' : 'Collection scheduled',
        missed
            ? 'Waiting for coordinator rescheduling.'
            : current >= 1
            ? dateLabel(request.confirmedDate)
            : 'Waiting for a confirmed date.',
      ),
      (
        'Materials collected',
        current >= 2
            ? dateLabel(readDate(request.data['collectedAt']))
            : 'Waiting for collection.',
      ),
      (
        'Centre receipt',
        current == 3
            ? dateLabel(request.receivedAt)
            : 'Waiting for measured weights.',
      ),
    ];
    return Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pickup progress',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 18),
          for (var index = 0; index < steps.length; index++)
            Padding(
              padding: EdgeInsets.only(
                bottom: index == steps.length - 1 ? 0 : 18,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedSwitcher(
                    duration: motion,
                    child: Icon(
                      missed && index == 1
                          ? Icons.event_busy_outlined
                          : index <= current
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked,
                      key: ValueKey((index <= current, missed && index == 1)),
                      color: missed && index == 1
                          ? scheme.error
                          : index <= current
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[index].$1,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: index <= current
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          steps[index].$2,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
