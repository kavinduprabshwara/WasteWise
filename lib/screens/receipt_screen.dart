import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/collection.dart';
import '../widgets/cloud_widgets.dart';
import '../widgets/common.dart';

String receiptSummary(CollectionRequest request) {
  if (request.status != 'received' || request.receivedAt == null) {
    throw const WorkflowFailure(
      'A centre receipt is available only after the materials are received.',
    );
  }
  return [
    'WasteWise - Centre receipt',
    'Request: ${request.reference}',
    'Resident: ${request.residentName}',
    'Area: ${titleCase(request.area)}',
    'Received: ${dateLabel(request.receivedAt)}',
    for (final material in request.materials)
      '${titleCase(material)}: ${(request.weights[material] ?? 0).toStringAsFixed(2)} kg',
    'Total measured weight: ${request.totalWeight.toStringAsFixed(2)} kg',
    'Recorded centre handover. No payment is recorded by WasteWise.',
  ].join('\n');
}

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.request});
  final CollectionRequest request;
  @override
  Widget build(BuildContext context) {
    final available =
        request.status == 'received' && request.receivedAt != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Centre receipt')),
      body: PageBody(
        maxWidth: 720,
        children: [
          if (!available)
            const Surface(
              child: Text(
                'A centre receipt is available after the materials are received.',
              ),
            ),
          if (available) ...[
            SectionTitle(
              'Recyclables received',
              subtitle: 'The recycling centre recorded these measured weights.',
              trailing: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.8, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
                curve: Curves.easeOutBack,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: const Padding(
                  padding: EdgeInsets.only(left: 12),
                  child: CircleAvatar(child: Icon(Icons.eco_rounded)),
                ),
              ),
            ),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Brand(),
                  const SizedBox(height: 24),
                  DetailLine('Request reference', request.reference),
                  DetailLine('Resident', request.residentName),
                  DetailLine('Pickup area', titleCase(request.area)),
                  DetailLine('Received on', dateLabel(request.receivedAt)),
                  const Divider(),
                  const SizedBox(height: 12),
                  for (final material in request.materials)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Row(
                        children: [
                          Expanded(child: Text(titleCase(material))),
                          Text(
                            '${(request.weights[material] ?? 0).toStringAsFixed(2)} kg',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  const Divider(),
                  const SizedBox(height: 12),
                  const Text('Total measured weight'),
                  Text(
                    '${request.totalWeight.toStringAsFixed(2)} kg',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'This is the recorded centre handover. Estimated bags are not used as measured weights.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              key: const Key('copy-receipt'),
              onPressed: () async {
                try {
                  await Clipboard.setData(
                    ClipboardData(text: receiptSummary(request)),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Receipt copied.')),
                    );
                  }
                } catch (error) {
                  if (context.mounted) {
                    showFailure(context, error);
                  }
                }
              },
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Copy receipt'),
            ),
          ],
        ],
      ),
    );
  }
}
