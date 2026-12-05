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
      'network-request-failed' ||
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
void showFailure(BuildContext context, Object error) =>
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            Icon(
              _failureIcon(error),
              color: Theme.of(context).colorScheme.onInverseSurface,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(workflowError(error))),
          ],
        ),
      ),
    );

bool _isConnectionError(Object error) =>
    error is FirebaseException &&
    const [
      'unavailable',
      'network-request-failed',
      'deadline-exceeded',
    ].contains(error.code);

IconData _failureIcon(Object error) => _isConnectionError(error)
    ? Icons.wifi_off_rounded
    : Icons.error_outline_rounded;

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

class InlineIssue extends StatelessWidget {
  const InlineIssue(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline,
                size: 20,
                color: scheme.onErrorContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: scheme.onErrorContainer, height: 1.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RetryView extends StatelessWidget {
  const RetryView({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Surface(
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.86, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    builder: (_, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: scheme.secondaryContainer,
                      foregroundColor: scheme.onSecondaryContainer,
                      child: Icon(_failureIcon(error), size: 28),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isConnectionError(error)
                        ? 'Connection unavailable'
                        : 'Unable to load this page',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(workflowError(error), textAlign: TextAlign.center),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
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
