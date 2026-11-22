import 'package:flutter/material.dart';
import '../models/pickup_request.dart';
import '../widgets/common.dart';

class PickupsScreen extends StatelessWidget {
  const PickupsScreen({
    super.key,
    required this.requests,
    required this.onRequest,
    required this.onDetail,
  });
  final List<PickupRequest> requests;
  final VoidCallback onRequest;
  final ValueChanged<PickupRequest> onDetail;
  @override
  Widget build(BuildContext context) => PageBody(
    maxWidth: 850,
    children: [
      const SectionTitle(
        'My pickups',
        subtitle: 'Your requests and their latest collection status.',
      ),
      if (requests.isEmpty)
        EmptyPickups(onRequest: onRequest)
      else ...[
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: onRequest,
            icon: const Icon(Icons.add_rounded),
            label: const Text('New request'),
          ),
        ),
        const SizedBox(height: 24),
        for (final request in requests)
          PickupCard(request: request, onTap: () => onDetail(request)),
      ],
    ],
  );
}
