import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/collection.dart';
import '../models/pickup_request.dart' show displayDate;
import '../theme.dart';
import 'common.dart';

String workflowError(Object error) {
  if (error is WorkflowFailure) return error.message;
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        'Your account cannot perform this action. Check your role or sign in again.',
      'unavailable' ||
      'deadline-exceeded' => 'Check your internet connection and try again.',
      'aborted' =>
        'This record changed while you were working. Refresh and try again.',
      _ => 'Unable to complete this action. Please try again.',
    };
  }
  return 'Unable to complete this action. Please try again.';
}

String dateLabel(DateTime? date) =>
    date == null ? 'Not set' : displayDate(date);
String titleCase(String value) =>
    value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
void showFailure(BuildContext context, Object error) => ScaffoldMessenger.of(
  context,
).showSnackBar(SnackBar(content: Text(workflowError(error))));

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(40),
      child: CircularProgressIndicator(),
    ),
  );
}

class RetryView extends StatelessWidget {
  const RetryView({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(workflowError(error), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

class CollectionCard extends StatelessWidget {
  const CollectionCard({super.key, required this.request, required this.onTap});
  final CollectionRequest request;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                request.reference,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Chip(
                label: Text(
                  request.statusLabel,
                  style: const TextStyle(color: Palette.ink),
                ),
                backgroundColor: request.status == 'missed'
                    ? const Color(0xFFFFE9D8)
                    : Palette.mint,
                side: BorderSide.none,
              ),
            ],
          ),
          Text(
            request.materials.map(titleCase).join(', '),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            '${request.residentName} · ${titleCase(request.area)} · ${request.bags} bags / boxes',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            request.confirmedDate == null
                ? 'Preferred: ${dateLabel(request.preferredDate)}'
                : '${request.status == 'missed' ? 'Last scheduled' : 'Confirmed'}: ${dateLabel(request.confirmedDate)}',
          ),
          TextButton(onPressed: onTap, child: const Text('View request')),
        ],
      ),
    ),
  );
}

class DetailLine extends StatelessWidget {
  const DetailLine(this.label, this.value, {super.key});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600, height: 1.5),
        ),
      ],
    ),
  );
}
