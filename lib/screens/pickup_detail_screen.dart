import 'package:flutter/material.dart';
import '../models/pickup_request.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PickupDetailScreen extends StatelessWidget {
  const PickupDetailScreen({super.key, required this.request});
  final PickupRequest request;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        request.id,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
    ),
    body: PageBody(
      maxWidth: 780,
      children: [
        const SectionTitle(
          'Your pickup request',
          subtitle: 'One clear view of the details and the next step.',
        ),
        Surface(
          color: Palette.mint,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.mark_email_read_outlined,
                size: 32,
                color: Palette.forest,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.status.label,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Waiting for a coordinator to confirm a pickup date. Your preferred date is not a confirmed booking.',
                      style: TextStyle(height: 1.6),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pickup details',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 24),
              _DetailRow(
                Icons.recycling_rounded,
                'Materials',
                request.materialLabel,
              ),
              _DetailRow(
                Icons.inventory_2_outlined,
                'Estimated quantity',
                '${request.bags} ${request.bags == 1 ? 'bag / box' : 'bags / boxes'}',
              ),
              _DetailRow(
                Icons.location_on_outlined,
                'Pickup address',
                request.address,
              ),
              _DetailRow(
                Icons.calendar_today_outlined,
                'Preferred date',
                displayDate(request.preferredDate),
              ),
              _DetailRow(
                Icons.event_available_outlined,
                'Confirmed date',
                'Not confirmed yet',
              ),
              if (request.notes.isNotEmpty)
                _DetailRow(Icons.notes_rounded, 'Notes', request.notes),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Collection journey',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 24),
              for (final status in PickupStatus.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 22),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        status.index <= request.status.index
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked,
                        color: status.index <= request.status.index
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              status.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              switch (status) {
                                PickupStatus.requested =>
                                  'Your request details are recorded.',
                                PickupStatus.scheduled =>
                                  'A coordinator confirms the date and collector.',
                                PickupStatus.collected =>
                                  'A collector records the handover.',
                                PickupStatus.received =>
                                  'The recycling centre confirms receipt.',
                              },
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                height: 1.5,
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
        ),
      ],
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: 22,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
