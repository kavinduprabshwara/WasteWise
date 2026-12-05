import 'package:flutter/material.dart';
import '../widgets/common.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Privacy and data')),
    body: const PageBody(
      maxWidth: 720,
      children: [
        SectionTitle('How WasteWise uses your data'),
        Surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PrivacySection(
                'Account and pickups',
                'Firebase Authentication signs you in. WasteWise stores your '
                    'profile, including your name, email, phone and any saved '
                    'pickup address or pin, in Cloud Firestore. Your requests '
                    'include the pickup address, materials, notes and any '
                    'photo you choose to attach.',
              ),
              _PrivacySection(
                'Who can see pickup details',
                'You can see your own requests. The coordinator can see '
                    'requests to plan collections, and collectors can see '
                    'their assigned requests. Centre staff see collected '
                    'and received requests to record and review receipts. '
                    'Pickup history records staff actions and measured weights.',
              ),
              _PrivacySection(
                'Location and external maps',
                'You can place a home pin by hand or use your device location. '
                    'The collector map uses GPS while it is visible. WasteWise '
                    'does not save the collector’s GPS in Firestore. Map tile '
                    'requests load the area you are viewing. OSRM receives '
                    'route coordinates when calculating road previews, including '
                    'the saved collector base if one is selected. WasteWise saves '
                    'the collector base on this device. '
                    'When you open Google Maps, it receives the pickup pin '
                    'or address needed for directions.',
              ),
              _PrivacySection(
                'Your choices',
                'You can update saved details in Settings → Your profile. '
                    'A home pin is needed when sending a pickup request. Attaching '
                    'a photo is optional. You can change '
                    'location permission in your device or browser settings.',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PrivacySection extends StatelessWidget {
  const _PrivacySection(this.title, this.description);

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(description, style: const TextStyle(height: 1.5)),
      ],
    ),
  );
}
