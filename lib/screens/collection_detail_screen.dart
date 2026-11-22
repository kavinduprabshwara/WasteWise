import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/collection_repository.dart';
import '../models/collection.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/cloud_widgets.dart';
import 'workflow_dialogs.dart';
import 'receipt_screen.dart';
import '../services/pickup_navigation.dart';
import '../widgets/pickup_progress.dart';

class CollectionDetailScreen extends StatefulWidget {
  const CollectionDetailScreen({
    super.key,
    required this.repository,
    required this.user,
    required this.requestId,
  });
  final CollectionRepository repository;
  final UserProfile user;
  final String requestId;
  @override
  State<CollectionDetailScreen> createState() => _CollectionDetailScreenState();
}

class _CollectionDetailScreenState extends State<CollectionDetailScreen> {
  late var request = widget.repository.watchRequest(widget.requestId);
  late final events = widget.repository.watchEvents(widget.requestId);
  bool busy = false;
  Future<void> act(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget photo(String encoded) {
    try {
      return Image.memory(
        base64Decode(encoded),
        height: 220,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const Text('Photo is unavailable.'),
      );
    } catch (_) {
      return const Text('Photo is unavailable.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pickup details')),
    body: StreamBuilder<CollectionRequest?>(
      stream: request,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return RetryView(
            error: snapshot.error!,
            onRetry: () => setState(
              () => request = widget.repository.watchRequest(widget.requestId),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        final r = snapshot.data;
        if (r == null) {
          return const Center(child: Text('This request is unavailable.'));
        }
        final coordinator = widget.user.role == UserRole.coordinator;
        final collector =
            widget.user.role == UserRole.collector &&
            r.collectorId == widget.user.id;
        final receiver = coordinator || widget.user.role == UserRole.centre;
        final explanation = switch (r.status) {
          'requested' =>
            'Your preferred date is not a confirmed booking. Waiting for an available collector; a coordinator can also review and schedule this request.',
          'scheduled' =>
            'Pickup is confirmed for ${dateLabel(r.confirmedDate)}, assigned to ${r.collectorName}.',
          'missed' =>
            'The pickup was missed and remains open for rescheduling. ${r.missedReason}',
          'collected' =>
            'The collector recorded the pickup. Centre receipt and measured weights are pending.',
          'received' =>
            'The recycling centre confirmed receipt and the measured material weights.',
          _ => 'Check the collection history below.',
        };
        return PageBody(
          maxWidth: 800,
          children: [
            SectionTitle(
              r.reference,
              subtitle: '${r.residentName} · ${titleCase(r.area)}',
            ),
            Surface(
              color: Palette.mint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.statusLabel,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(explanation, style: const TextStyle(height: 1.6)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (coordinator &&
                ['requested', 'scheduled', 'missed'].contains(r.status)) ...[
              FilledButton(
                onPressed: busy
                    ? null
                    : () => act(
                        () => scheduleRequest(
                          context,
                          widget.repository,
                          widget.user,
                          r,
                        ),
                      ),
                child: Text(
                  r.status == 'missed'
                      ? 'Reschedule pickup'
                      : 'Schedule / reassign pickup',
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (collector && r.status == 'scheduled') ...[
              FilledButton(
                onPressed: busy
                    ? null
                    : () => act(
                        () => showDialog<bool>(
                          context: context,
                          barrierDismissible: false,
                          builder: (_) => WorkflowDialog(
                            title: 'Confirm collection',
                            confirm: 'Mark collected',
                            fields: (ctx, refresh, b) => [
                              Text(
                                'Confirm that you collected the sorted materials for ${r.reference}.',
                              ),
                            ],
                            action: () => widget.repository.recordPickup(
                              widget.user,
                              r.id,
                              collected: true,
                            ),
                          ),
                        ).then((_) {}),
                      ),
                child: const Text('Mark collected'),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => act(
                        () => markMissed(
                          context,
                          widget.repository,
                          widget.user,
                          r,
                        ),
                      ),
                child: const Text('Record missed pickup'),
              ),
              const SizedBox(height: 16),
            ],
            if (receiver && r.status == 'collected') ...[
              FilledButton(
                onPressed: busy
                    ? null
                    : () => act(
                        () => recordReceipt(
                          context,
                          widget.repository,
                          widget.user,
                          r,
                        ),
                      ),
                child: const Text('Record centre receipt'),
              ),
              const SizedBox(height: 16),
            ],
            if (busy) const LinearProgressIndicator(),
            if (r.status == 'received' && r.receivedAt != null) ...[
              OutlinedButton.icon(
                key: const Key('view-centre-receipt'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReceiptScreen(request: r),
                  ),
                ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('View centre receipt'),
              ),
              const SizedBox(height: 20),
            ],
            PickupProgress(request: r),
            const SizedBox(height: 20),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DetailLine(
                    'Materials',
                    r.materials.map(titleCase).join(', '),
                  ),
                  DetailLine('Estimated quantity', '${r.bags} bags / boxes'),
                  DetailLine('Pickup address', r.address),
                  DetailLine('Phone', r.phone),
                  DetailLine('Preferred date', dateLabel(r.preferredDate)),
                  if (r.confirmedDate != null)
                    DetailLine(
                      r.status == 'missed'
                          ? 'Last scheduled date'
                          : 'Confirmed date',
                      dateLabel(r.confirmedDate),
                    ),
                  if (r.collectorName != null)
                    DetailLine('Assigned collector', r.collectorName!),
                  if (r.notes.isNotEmpty) DetailLine('Resident notes', r.notes),
                  if (r.status == 'received') ...[
                    DetailLine(
                      'Total received',
                      '${r.totalWeight.toStringAsFixed(2)} kg',
                    ),
                    for (final entry in r.weights.entries)
                      if (entry.value > 0)
                        DetailLine(
                          '${titleCase(entry.key)} received',
                          '${entry.value.toStringAsFixed(2)} kg',
                        ),
                    DetailLine('Receipt date', dateLabel(r.receivedAt)),
                  ],
                  OutlinedButton.icon(
                    onPressed: () => act(() async {
                      final uri = pickupDirections([r]);
                      if (!await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      )) {
                        throw const WorkflowFailure(
                          'Unable to open maps on this device.',
                        );
                      }
                    }),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Directions to this home'),
                  ),
                  if (r.photo.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    photo(r.photo),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Collection history',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 18),
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: events,
                    builder: (context, s) {
                      if (s.hasError) {
                        return const Text(
                          'Unable to load history. Reopen this request to try again.',
                        );
                      }
                      if (!s.hasData) return const LoadingView();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final event in s.data!)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${titleCase(event['status'] as String)} · ${event['actorName']}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(event['note'] as String),
                                        Text(
                                          dateLabel(readDate(event['at'])),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
