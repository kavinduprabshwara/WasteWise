import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../data/collection_repository.dart';
import '../models/collection.dart';
import '../widgets/cloud_widgets.dart';

typedef DialogFields =
    List<Widget> Function(
      BuildContext context,
      VoidCallback refresh,
      bool busy,
    );

class WorkflowDialog extends StatefulWidget {
  const WorkflowDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.action,
    this.confirm = 'Save',
  });
  final String title, confirm;
  final DialogFields fields;
  final Future<void> Function() action;
  @override
  State<WorkflowDialog> createState() => _WorkflowDialogState();
}

class _WorkflowDialogState extends State<WorkflowDialog> {
  final form = GlobalKey<FormState>();
  bool busy = false;
  String? error;
  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.action();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => error = workflowError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...widget.fields(context, () => setState(() {}), busy),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'Saving…' : widget.confirm),
        ),
      ],
    ),
  );
}

Future<void> planTrip(
  BuildContext context,
  CollectionRepository repo,
  UserProfile actor,
  List<UserProfile> people,
  List<String> areas,
) async {
  final collectors = people.where((p) => p.role == UserRole.collector).toList();
  if (collectors.isEmpty) {
    throw const WorkflowFailure(
      'No collectors are available. Ask a worker to register, then assign the Collector role in Team.',
    );
  }
  if (areas.isEmpty) {
    throw const WorkflowFailure(
      'A resident needs to submit a pickup request before you plan an area trip.',
    );
  }
  final name = TextEditingController();
  String? collectorId;
  String? area;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime date = today.add(const Duration(days: 1));
  try {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WorkflowDialog(
        title: 'Plan an area trip',
        confirm: 'Create trip',
        fields: (ctx, refresh, busy) => [
          TextFormField(
            controller: name,
            enabled: !busy,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Trip name'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Enter a trip name.' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: area,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pickup area'),
            items: areas
                .map(
                  (a) => DropdownMenuItem(value: a, child: Text(titleCase(a))),
                )
                .toList(),
            onChanged: busy
                ? null
                : (v) {
                    area = v;
                    refresh();
                  },
            validator: (v) => v == null ? 'Choose an area.' : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: collectorId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Assign collector'),
            items: collectors
                .map(
                  (p) => DropdownMenuItem(
                    value: p.id,
                    child: Text(
                      '${p.name} (${p.email})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: busy
                ? null
                : (v) {
                    collectorId = v;
                    refresh();
                  },
            validator: (v) => v == null ? 'Choose a collector.' : null,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      firstDate: today,
                      lastDate: today.add(const Duration(days: 90)),
                      initialDate: date,
                    );
                    if (picked != null && ctx.mounted) {
                      date = picked;
                      refresh();
                    }
                  },
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(dateLabel(date)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Create the trip, then assign open requests in the same area. Trips group pickups; they do not optimise driving routes.',
          ),
        ],
        action: () => repo.createTrip(
          coordinator: actor,
          collector: collectors.firstWhere((p) => p.id == collectorId),
          name: name.text,
          area: area!,
          date: date,
        ),
      ),
    );
  } finally {
    name.dispose();
  }
}

Future<void> scheduleRequest(
  BuildContext context,
  CollectionRepository repo,
  UserProfile actor,
  CollectionRequest request,
) async {
  final all = await repo.loadTrips(actor);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final available = all
      .where((t) => t.area == request.area && !t.date.isBefore(today))
      .toList();
  if (available.isEmpty) {
    throw const WorkflowFailure(
      'No upcoming trip matches this area. Create a trip in Trips first.',
    );
  }
  if (!context.mounted) return;
  String? tripId;
  await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => WorkflowDialog(
      title: request.status == 'missed'
          ? 'Reschedule pickup'
          : 'Confirm pickup schedule',
      confirm: 'Confirm schedule',
      fields: (ctx, refresh, busy) => [
        Text('${request.reference} · ${titleCase(request.area)}'),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: tripId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Trip and collector'),
          items: available
              .map(
                (t) => DropdownMenuItem(
                  value: t.id,
                  child: Text(
                    '${t.name} · ${dateLabel(t.date)} · ${t.collectorName}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: busy
              ? null
              : (v) {
                  tripId = v;
                  refresh();
                },
          validator: (v) => v == null ? 'Choose a trip.' : null,
        ),
        const SizedBox(height: 12),
        const Text(
          'This action confirms the date and assigns the trip collector.',
        ),
      ],
      action: () => repo.schedule(
        actor,
        request.id,
        available.firstWhere((t) => t.id == tripId),
      ),
    ),
  );
}

Future<void> markMissed(
  BuildContext context,
  CollectionRepository repo,
  UserProfile actor,
  CollectionRequest request,
) async {
  final reason = TextEditingController();
  try {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WorkflowDialog(
        title: 'Record a missed pickup',
        confirm: 'Mark missed',
        fields: (ctx, refresh, busy) => [
          const Text(
            'The request stays open so a coordinator can reschedule it.',
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: reason,
            enabled: !busy,
            maxLines: 3,
            maxLength: 250,
            decoration: const InputDecoration(labelText: 'Reason'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Enter a reason.' : null,
          ),
        ],
        action: () => repo.recordPickup(
          actor,
          request.id,
          collected: false,
          reason: reason.text,
        ),
      ),
    );
  } finally {
    reason.dispose();
  }
}

Future<void> recordReceipt(
  BuildContext context,
  CollectionRepository repo,
  UserProfile actor,
  CollectionRequest request,
) async {
  final fields = {
    for (final material in request.materials) material: TextEditingController(),
  };
  try {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WorkflowDialog(
        title: 'Record centre receipt',
        confirm: 'Confirm receipt',
        fields: (ctx, refresh, busy) => [
          Text(
            'Enter the measured weights for ${request.reference}. Estimated bags are not used as a weight.',
          ),
          const SizedBox(height: 16),
          for (final entry in fields.entries) ...[
            TextFormField(
              controller: entry.value,
              enabled: !busy,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: '${titleCase(entry.key)} (kg)',
              ),
              validator: (v) {
                final n = double.tryParse(v ?? '');
                return n == null || !n.isFinite || n < 0 || n > 10000
                    ? 'Enter a weight from 0 to 10,000 kg.'
                    : null;
              },
            ),
            const SizedBox(height: 12),
          ],
          const Text(
            'At least one material must have a positive measured weight. A receipt can only be recorded once.',
          ),
        ],
        action: () => repo.receive(actor, request.id, {
          for (final material in ['plastic', 'paper', 'cardboard'])
            material: double.tryParse(fields[material]?.text ?? '') ?? 0,
        }),
      ),
    );
  } finally {
    for (final c in fields.values) {
      c.dispose();
    }
  }
}

Future<void> addStaffAccount(
  BuildContext context,
  CollectionRepository repo,
  UserProfile coordinator,
) async {
  final name = TextEditingController(),
      email = TextEditingController(),
      phone = TextEditingController();
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789!@#';
  final random = Random.secure();
  final password = TextEditingController(
    text: List.generate(
      16,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join(),
  );
  var role = UserRole.collector;
  var hidden = true;
  try {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WorkflowDialog(
        title: 'Add staff account',
        confirm: 'Create staff account',
        fields: (ctx, refresh, busy) => [
          const Text(
            'Create an account once for a known employee. Residents cannot choose a staff role during public registration.',
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: name,
            enabled: !busy,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Staff full name'),
            validator: (v) => (v?.trim().length ?? 0) < 2
                ? 'Enter the staff member’s name.'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: email,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Staff email'),
            validator: (v) =>
                RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v?.trim() ?? '')
                ? null
                : 'Enter a valid email.',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: phone,
            enabled: !busy,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Staff phone'),
            validator: (v) =>
                RegExp(r'^[+0-9 ()-]{7,20}$').hasMatch(v?.trim() ?? '')
                ? null
                : 'Enter a valid phone number.',
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<UserRole>(
            initialValue: role,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Staff role'),
            items: const [
              DropdownMenuItem(
                value: UserRole.collector,
                child: Text('Collector / Driver'),
              ),
              DropdownMenuItem(
                value: UserRole.centre,
                child: Text('Centre staff'),
              ),
            ],
            onChanged: busy
                ? null
                : (v) {
                    role = v!;
                    refresh();
                  },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: password,
            enabled: !busy,
            obscureText: hidden,
            decoration: InputDecoration(
              labelText: 'Temporary password',
              suffixIcon: IconButton(
                tooltip: hidden ? 'Show password' : 'Hide password',
                onPressed: busy
                    ? null
                    : () {
                        hidden = !hidden;
                        refresh();
                      },
                icon: Icon(
                  hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (v) =>
                (v?.length ?? 0) < 8 ? 'Use at least 8 characters.' : null,
          ),
          const SizedBox(height: 12),
          const Text(
            'The staff member signs in on the same login screen. Their account opens the assigned staff dashboard automatically. They can use Forgot password to set their own password.',
          ),
        ],
        action: () => repo.createStaffAccount(
          coordinator,
          name: name.text,
          email: email.text,
          phone: phone.text,
          temporaryPassword: password.text,
          role: role,
        ),
      ),
    );
    if (saved == true && context.mounted) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Staff account ready'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${name.text.trim()} · ${role.label}'),
              const SizedBox(height: 12),
              SelectableText(email.text.trim()),
              const SizedBox(height: 8),
              const Text(
                'Share these sign-in details privately. The password is not stored in the profile.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(
                    text:
                        'Email: ${email.text.trim()}\nTemporary password: ${password.text}',
                  ),
                );
              },
              child: const Text('Copy sign-in details'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    }
  } finally {
    for (final field in [name, email, phone, password]) {
      field.dispose();
    }
  }
}
