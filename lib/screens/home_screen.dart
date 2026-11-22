import 'package:flutter/material.dart';
import '../models/pickup_request.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.requests,
    required this.onRequest,
    required this.onViewAll,
    required this.onDetail,
  });
  final List<PickupRequest> requests;
  final void Function([RecyclableMaterial? material]) onRequest;
  final VoidCallback onViewAll;
  final ValueChanged<PickupRequest> onDetail;

  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      Text(
        'YOUR RECYCLING SPACE',
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.7,
        ),
      ),
      const SizedBox(height: 10),
      const SectionTitle(
        'Good things start at home.',
        subtitle: 'Give your sorted recyclables a clear next step.',
      ),
      _Hero(onRequest: () => onRequest()),
      const SizedBox(height: 32),
      const SectionTitle(
        'What are you recycling?',
        subtitle: 'Choose a material to start a pickup request.',
      ),
      LayoutBuilder(
        builder: (context, c) => Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final type in RecyclableMaterial.values)
              SizedBox(
                width: c.maxWidth >= 600 ? (c.maxWidth - 28) / 3 : c.maxWidth,
                child: _MaterialCard(type: type, onTap: () => onRequest(type)),
              ),
          ],
        ),
      ),
      const SizedBox(height: 32),
      SectionTitle(
        'Your pickups',
        trailing: TextButton(
          onPressed: onViewAll,
          child: const Text('View all'),
        ),
      ),
      if (requests.isEmpty)
        EmptyPickups(onRequest: () => onRequest())
      else ...[
        Text(
          '${requests.length} ${requests.length == 1 ? 'request' : 'requests'} in this session',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        for (final request in requests.take(2))
          PickupCard(request: request, onTap: () => onDetail(request)),
      ],
      const SizedBox(height: 24),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.tips_and_updates_outlined,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'A quick prep tip: keep paper dry, empty plastic bottles and flatten cardboard boxes.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
    ],
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onRequest});
  final VoidCallback onRequest;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide = c.maxWidth >= 650;
      final copy = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF315F4D),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.eco_outlined, color: Color(0xFFCEE69E), size: 15),
                SizedBox(width: 7),
                Flexible(
                  child: Text(
                    'A new home for your recyclables',
                    style: TextStyle(
                      color: Color(0xFFE0EED4),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Sorted at home.\nReady for pickup.',
            style: TextStyle(
              color: Colors.white,
              fontSize: wide ? 44 : 35,
              fontWeight: FontWeight.w800,
              height: 1.12,
              letterSpacing: -1.4,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Request a collection for your plastic, paper and cardboard. Follow every step in one place.',
            style: TextStyle(
              color: Color(0xFFD3E1D5),
              height: 1.7,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 26),
          FilledButton.icon(
            key: const Key('hero-request'),
            onPressed: onRequest,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD6EAA9),
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Request pickup'),
          ),
        ],
      );
      return Container(
        padding: EdgeInsets.all(wide ? 34 : 26),
        decoration: BoxDecoration(
          color: Palette.forest,
          borderRadius: BorderRadius.circular(28),
        ),
        child: wide
            ? Row(
                children: [
                  Expanded(child: copy),
                  const SizedBox(width: 20),
                  const SizedBox(
                    width: 215,
                    height: 240,
                    child: _RecyclingIllustration(),
                  ),
                ],
              )
            : copy,
      );
    },
  );
}

class _RecyclingIllustration extends StatelessWidget {
  const _RecyclingIllustration();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 210,
          height: 210,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF2A6047),
          ),
        ),
        Positioned(
          top: 0,
          right: 15,
          child: Transform.rotate(
            angle: 0.4,
            child: const Icon(
              Icons.eco_rounded,
              color: Color(0xFFB5D77A),
              size: 72,
            ),
          ),
        ),
        const Positioned(
          top: 42,
          left: 2,
          child: Icon(
            Icons.auto_awesome_rounded,
            color: Color(0xFFD2E9A4),
            size: 25,
          ),
        ),
        const Positioned(
          bottom: 30,
          left: 2,
          child: _Bin(
            icon: Icons.water_drop_outlined,
            color: Color(0xFFCADFDF),
            height: 95,
          ),
        ),
        const Positioned(
          bottom: 30,
          left: 73,
          child: _Bin(
            icon: Icons.article_outlined,
            color: Color(0xFFD6EAA9),
            height: 120,
          ),
        ),
        const Positioned(
          bottom: 30,
          right: 0,
          child: _Bin(
            icon: Icons.inventory_2_outlined,
            color: Color(0xFFF0D7AC),
            height: 100,
          ),
        ),
        Positioned(
          bottom: 10,
          child: Container(
            width: 205,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFF41765B),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Bin extends StatelessWidget {
  const _Bin({required this.icon, required this.color, required this.height});
  final IconData icon;
  final Color color;
  final double height;
  @override
  Widget build(BuildContext context) => Container(
    width: 66,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: Palette.forest, size: 29),
        const SizedBox(height: 10),
        Container(
          width: 25,
          height: 4,
          decoration: BoxDecoration(
            color: Palette.forest.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ],
    ),
  );
}

class _MaterialCard extends StatelessWidget {
  const _MaterialCard({required this.type, required this.onTap});
  final RecyclableMaterial type;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: Theme.of(context).dividerColor),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: type.color,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(type.icon, color: Palette.forest),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    type.hint,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.north_east_rounded,
              size: 17,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    ),
  );
}
