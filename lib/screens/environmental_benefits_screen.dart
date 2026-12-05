import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/common.dart';

class EnvironmentalBenefitsScreen extends StatelessWidget {
  const EnvironmentalBenefitsScreen({super.key});

  static const _benefits = [
    (
      Icons.forest_outlined,
      'Conserve natural resources',
      'Recovered paper and cardboard supply fibres for making new paper products. Using those fibres can reduce demand for fresh wood pulp. Recovered plastics can supply material for new plastic products, reducing the need to produce some new plastic from raw materials.',
      'A new box made with recovered fibres can give an old delivery box a second life.',
    ),
    (
      Icons.delete_outline_rounded,
      'Send less waste to landfills',
      'When materials are successfully recovered and used again, they take a different path from waste that is buried or burned. Recycling saves disposal space and keeps useful materials in circulation. How much is recovered depends on what local facilities accept and process.',
      'A cardboard box becomes useful packaging again when its fibres are recovered and used by a mill.',
    ),
    (
      Icons.bolt_outlined,
      'Use energy more efficiently',
      'Making a product starts long before it reaches a shop. Extracting raw materials, moving them and processing them all take energy. Manufacturing with recycled feedstock can avoid some of those steps. The energy savings depend on the material, the factory and how far it travels.',
      'At a paper mill, already-made fibres can be separated in water and formed into new sheets.',
    ),
    (
      Icons.air_rounded,
      'Reduce pollution and emissions',
      'When recovered material replaces some new material, there can be less pollution and fewer greenhouse gas emissions from extracting and processing raw resources. Collection, transport and recycling still use energy, so the overall benefit varies with how each material is handled.',
      'Using recycled content can reduce the part of a product’s footprint that comes from making fresh raw material.',
    ),
  ];

  static const _materials = [
    (
      Icons.water_drop_outlined,
      'Plastic',
      'Accepted plastic is separated by type before processing. It can be turned into flakes or pellets for making products such as containers or fibres, depending on the plastic type and the recycler.',
    ),
    (
      Icons.description_outlined,
      'Paper',
      'Recovered paper is broken down into pulp. Usable fibres can be cleaned and made into products such as new paper or packaging. The kind of paper and the quality of its fibres affect where it can be used again.',
    ),
    (
      Icons.inventory_2_outlined,
      'Cardboard',
      'Cardboard can be re-pulped so its useful fibres go into new board or corrugated boxes. Mills may mix recovered fibres with fresh fibres to give finished packaging the strength it needs.',
    ),
  ];

  Future<void> _openSource(BuildContext context) async {
    const url = 'https://www.epa.gov/recycle/recycling-basics-and-benefits';
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // Some devices have no browser available to open external links.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the EPA guide.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Environmental benefits')),
      body: PageBody(
        maxWidth: 1040,
        children: [
          const _ImpactHero(),
          const SizedBox(height: 32),
          const SectionTitle(
            'What recycling changes',
            subtitle:
                'Four ways recovered materials can benefit the environment.',
          ),
          _ImpactGrid(
            columns: 2,
            children: [
              for (final (icon, title, body, example) in _benefits)
                _ImpactCard(
                  icon: icon,
                  title: title,
                  body: body,
                  example: example,
                ),
            ],
          ),
          const SizedBox(height: 32),
          const SectionTitle(
            'A second life for everyday materials',
            subtitle:
                'What can happen to plastic, paper and cardboard after sorting.',
          ),
          _ImpactGrid(
            columns: 3,
            children: [
              for (final (icon, title, body) in _materials)
                _ImpactCard(icon: icon, title: title, body: body),
            ],
          ),
          const SizedBox(height: 24),
          Surface(
            color: scheme.secondaryContainer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'The bigger picture',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Reducing what we buy and reusing what we have can avoid waste in the first place. Recycling gives useful materials another route when products reach the end of their first use.',
                  style: TextStyle(height: 1.55),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _openSource(context),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Read the EPA recycling guide'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImpactHero extends StatelessWidget {
  const _ImpactHero();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) {
      final wide = limits.maxWidth >= 650;
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        builder: (_, opacity, child) => Opacity(opacity: opacity, child: child),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/environment/forest-river.webp',
                  fit: BoxFit.cover,
                  alignment: wide ? Alignment.center : const Alignment(0.22, 0),
                  excludeFromSemantics: true,
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: wide
                          ? Alignment.centerLeft
                          : Alignment.bottomCenter,
                      end: wide ? Alignment.centerRight : Alignment.topCenter,
                      colors: const [
                        Color(0xFF102C22),
                        Color(0xE0102C22),
                        Color(0x16102C22),
                      ],
                      stops: wide ? const [0, 0.46, 1] : const [0, 0.57, 1],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: wide
                    ? const EdgeInsets.fromLTRB(36, 52, 36, 40)
                    : const EdgeInsets.fromLTRB(22, 116, 22, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 490),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.eco_outlined,
                        color: Color(0xFFDFF1C5),
                        size: 28,
                      ),
                      const SizedBox(height: 10),
                      Semantics(
                        header: true,
                        child: Text(
                          'How recycling helps the planet',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: wide ? 44 : 30,
                            height: 1.06,
                            letterSpacing: -1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'A used bottle or cardboard box can become material for something new. That gives us a way to use fewer fresh resources and send less waste for disposal.',
                        style: TextStyle(
                          color: Color(0xFFF1F7EB),
                          fontSize: 15,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ImpactGrid extends StatelessWidget {
  const _ImpactGrid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, limits) {
      final count = limits.maxWidth >= (columns == 3 ? 780 : 600) ? columns : 1;
      const gap = 14.0;
      final width = (limits.maxWidth - (count - 1) * gap) / count;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _ImpactCard extends StatelessWidget {
  const _ImpactCard({
    required this.icon,
    required this.title,
    required this.body,
    this.example,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? example;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Surface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Icon(icon, size: 23, color: scheme.onSecondaryContainer),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.55),
          ),
          if (example case final text?) ...[
            const SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: scheme.primary, width: 2),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Text(
                  text,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
