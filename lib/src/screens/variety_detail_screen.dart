// Detailed, scrollable guide for one variety, including overview, traits,
// ripeness guidance, regional notes, and storage/use information.
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class VarietyDetailScreen extends StatefulWidget {
  const VarietyDetailScreen({super.key, required this.variety});

  final BananaVariety variety;

  @override
  State<VarietyDetailScreen> createState() => _VarietyDetailScreenState();
}

class _VarietyDetailScreenState extends State<VarietyDetailScreen> {
  BananaVariety get variety => widget.variety;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder:
              (context, innerBoxIsScrolled) => [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: 320,
                  backgroundColor: AppColors.background,
                  automaticallyImplyLeading: false,
                  leading: _HeroAction(
                    icon: Icons.arrow_back,
                    label: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  actions: [
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _HeroAction(
                        icon: Icons.share_outlined,
                        label: 'Share variety',
                        onPressed: () => _shareVariety(context),
                      ),
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.parallax,
                    title: Text(
                      variety.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        shadows: [
                          Shadow(color: Colors.black54, blurRadius: 10),
                        ],
                      ),
                    ),
                    background: _VarietyHeroBackground(variety: variety),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                    child: SizedBox(
                      height: 108,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _QuickFactCard(
                            icon: Icons.straighten,
                            label: 'Typical length',
                            value: variety.length.replaceFirst('Typical ', ''),
                            color: AppColors.blue,
                          ),
                          _QuickFactCard(
                            icon: Icons.category_outlined,
                            label: 'Category',
                            value: variety.category,
                            color: AppColors.freshGreen,
                          ),
                          _QuickFactCard(
                            icon: Icons.restaurant_outlined,
                            label: 'Flavour',
                            value: variety.flavour,
                            color: AppColors.gold,
                          ),
                          _QuickFactCard(
                            icon: Icons.texture_outlined,
                            label: 'Texture',
                            value: variety.texture,
                            color: AppColors.purple,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _SectionTabBarDelegate(
                    child: Material(
                      color: AppColors.background,
                      child: TabBar(
                        indicatorColor: AppColors.gold,
                        indicatorWeight: 2,
                        labelColor: AppColors.gold,
                        unselectedLabelColor: AppColors.muted,
                        labelStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                        tabs: const [
                          Tab(text: 'Overview'),
                          Tab(text: 'Traits'),
                          Tab(text: 'Ripeness'),
                          Tab(text: 'Uses'),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
          body: TabBarView(
            children: [
              _sectionPage(0, [
                _DetailSection(
                  icon: Icons.info_outline,
                  title: 'About ${variety.name}',
                  color: AppColors.gold,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        variety.scientificName,
                        style: TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        variety.description,
                        style: TextStyle(
                          color: AppColors.text,
                          height: 1.55,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _InlineInfo(
                        icon: Icons.lightbulb_outline,
                        title: 'Did you know?',
                        text: variety.funFact,
                        color: AppColors.gold,
                      ),
                    ],
                  ),
                ),
              ]),
              _sectionPage(1, [
                _DetailSection(
                  icon: Icons.search,
                  title: 'Key identifying traits',
                  color: AppColors.freshGreen,
                  child: Column(
                    children: [
                      _LengthRangeVisual(length: variety.length),
                      _MarkerCard(
                        icon: Icons.visibility_outlined,
                        title: 'Appearance',
                        text: variety.visualFeatures,
                        color: AppColors.freshGreen,
                      ),
                      _MarkerCard(
                        icon: Icons.restaurant_outlined,
                        title: 'Flavour',
                        text: variety.flavour,
                        color: AppColors.gold,
                      ),
                      _MarkerCard(
                        icon: Icons.texture_outlined,
                        title: 'Texture',
                        text: variety.texture,
                        color: AppColors.purple,
                      ),
                    ],
                  ),
                ),
              ]),
              _sectionPage(2, [
                _DetailSection(
                  icon: Icons.wb_sunny_outlined,
                  title: 'Ripeness guide',
                  color: AppColors.blue,
                  child: _RipenessGuide(variety: variety),
                ),
              ]),
              _sectionPage(3, [
                _DetailSection(
                  icon: Icons.restaurant,
                  title: 'Common uses',
                  color: AppColors.gold,
                  child: Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children:
                        variety.commonUses
                            .map((use) => _UseTag(label: use))
                            .toList(),
                  ),
                ),
                const SizedBox(height: 18),
                AppCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.menu_book_outlined, color: AppColors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Reference',
                              style: TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              variety.reference,
                              style: TextStyle(
                                color: AppColors.muted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionPage(int index, List<Widget> children) {
    return ListView(
      key: PageStorageKey('variety-${variety.name}-section-$index'),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
      children: children,
    );
  }

  Future<void> _shareVariety(BuildContext context) async {
    final text = '''${variety.name}
${variety.scientificName}

Category: ${variety.category}
Typical size: ${variety.length.replaceFirst('Typical ', '')}
Visual cues: ${variety.visualFeatures}
Common uses: ${variety.commonUses.join(', ')}

Shared from BananaID.''';

    try {
      await Share.share(text, subject: variety.name);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to open sharing options. Please try again.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }
}

class _VarietyHeroBackground extends StatelessWidget {
  const _VarietyHeroBackground({required this.variety});

  final BananaVariety variety;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          variety.imageAsset,
          fit: BoxFit.cover,
          errorBuilder:
              (context, error, stackTrace) => ColoredBox(
                color: AppColors.cardAlt,
                child: Icon(Icons.eco_outlined, color: variety.color, size: 52),
              ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0x5507140C),
                const Color(0x0007140C),
                AppColors.background.withValues(alpha: 0.96),
              ],
              stops: const [0, 0.4, 1],
            ),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  variety.category.toUpperCase(),
                  style: TextStyle(
                    color: AppColors.background,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                variety.scientificName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.background.withValues(alpha: 0.58),
        foregroundColor: AppColors.text,
        minimumSize: const Size(44, 44),
      ),
      icon: Icon(icon),
    );
  }
}

class _QuickFactCard extends StatelessWidget {
  const _QuickFactCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 152,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTabBarDelegate extends SliverPersistentHeaderDelegate {
  const _SectionTabBarDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 48;

  @override
  double get maxExtent => 48;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;

  @override
  bool shouldRebuild(covariant _SectionTabBarDelegate oldDelegate) =>
      oldDelegate.child != child;
}

class _SectionNavigation extends StatelessWidget {
  const _SectionNavigation({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const labels = ['Overview', 'Traits', 'Ripeness', 'Uses'];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: List.generate(labels.length, (index) {
          final selected = selectedIndex == index;
          return Expanded(
            child: InkWell(
              onTap: () => onSelected(index),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Center(
                      child: Text(
                        labels[index],
                        maxLines: 1,
                        style: TextStyle(
                          color: selected ? AppColors.gold : AppColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    height: 2,
                    color: selected ? AppColors.gold : Colors.transparent,
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    super.key,
    required this.icon,
    required this.title,
    required this.color,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 19),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _MarkerCard extends StatelessWidget {
  const _MarkerCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LengthRangeVisual extends StatelessWidget {
  const _LengthRangeVisual({required this.length});

  final String length;

  @override
  Widget build(BuildContext context) {
    final values =
        RegExp(r'\d+(?:\.\d+)?')
            .allMatches(length)
            .map((match) => double.parse(match.group(0)!))
            .toList();
    final displayValue = length
        .replaceFirst('Typical ', '')
        .replaceAll('-', '–');

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.straighten, color: AppColors.blue, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Typical fruit length',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                displayValue,
                style: TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (values.length >= 2) ...[
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                const scaleMaximum = 40.0;
                final start = (values[0] / scaleMaximum).clamp(0.0, 1.0);
                final end = (values[1] / scaleMaximum).clamp(start, 1.0);
                final left = constraints.maxWidth * start;
                final width = constraints.maxWidth * (end - start);

                return SizedBox(
                  height: 10,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.cardAlt,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      Positioned(
                        left: left,
                        top: 0,
                        bottom: 0,
                        width: width.clamp(6.0, constraints.maxWidth),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColors.blue, AppColors.freshGreen],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '0 cm',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
                Text(
                  '40 cm',
                  style: TextStyle(color: AppColors.muted, fontSize: 11),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'A typical numeric range is not listed for this variety.',
              style: TextStyle(color: AppColors.muted, height: 1.35),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Reference range only; actual fruit size can vary.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _RipenessGuide extends StatefulWidget {
  const _RipenessGuide({required this.variety});

  final BananaVariety variety;

  @override
  State<_RipenessGuide> createState() => _RipenessGuideState();
}

class _RipenessGuideState extends State<_RipenessGuide> {
  int _selectedStage = 0;

  BananaVariety get variety => widget.variety;
  bool get _usesRedPeelGuide => variety.name == 'Pisang Raja Udang';

  static const _stages = [
    _BananaRipenessStage(
      label: 'Green',
      detail: 'Green peel.',
      color: Color(0xFF548D3E),
    ),
    _BananaRipenessStage(
      label: 'Breaking yellow',
      detail: 'Light green peel beginning to turn yellow.',
      color: Color(0xFF8FA64A),
    ),
    _BananaRipenessStage(
      label: 'Yellowish',
      detail: 'Peel is yellowish.',
      color: Color(0xFFB8B845),
    ),
    _BananaRipenessStage(
      label: 'Mostly yellow',
      detail: 'Peel is greenish-yellow, with more yellow than green.',
      color: Color(0xFFD2C943),
    ),
    _BananaRipenessStage(
      label: 'Green tips',
      detail: 'Yellow peel with green tips.',
      color: Color(0xFFF0D343),
      greenTips: true,
    ),
    _BananaRipenessStage(
      label: 'Yellow',
      detail: 'Yellow peel.',
      color: Color(0xFFFFD439),
    ),
    _BananaRipenessStage(
      label: 'Brown flecks',
      detail: 'Yellow peel flecked with brown.',
      color: Color(0xFFFFD439),
      brownFlecks: true,
    ),
  ];

  static const _redPeelStages = [
    _BananaRipenessStage(
      label: 'Red-purple',
      detail: 'Immature Red Dacca peel is described as red-purple.',
      color: Color(0xFF54233C),
    ),
    _BananaRipenessStage(
      label: 'Deep purple-red',
      detail:
          'A deeper red-purple tone; this is an illustrative in-between stage.',
      color: Color(0xFF702840),
    ),
    _BananaRipenessStage(
      label: 'Reddish',
      detail: 'The peel appears more red than purple; firmness still matters.',
      color: Color(0xFF96363B),
    ),
    _BananaRipenessStage(
      label: 'Red-orange',
      detail: 'A transition toward the mature orange-red peel description.',
      color: Color(0xFFB94A35),
    ),
    _BananaRipenessStage(
      label: 'Orange-red',
      detail: 'USDA-ARS describes mature Red Dacca peel as orange-red.',
      color: Color(0xFFD75D37),
    ),
    _BananaRipenessStage(
      label: 'Deep red',
      detail:
          'Ripe red bananas are also described with a deep red or maroon rind.',
      color: Color(0xFF8E2B3B),
    ),
    _BananaRipenessStage(
      label: 'Darkening',
      detail:
          'Darkening or brown marks can accompany aging; they are not a precise ripeness test.',
      color: Color(0xFF4A2933),
      brownFlecks: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final summary = variety.ripenessSummary.toLowerCase();
    final checksFirmness = summary.contains('firmness');
    final showsColourChange =
        summary.contains('yellowing') || summary.contains('green to yellow');
    final ripeColour =
        summary.contains('golden') ? const Color(0xFFFFD34F) : AppColors.gold;

    final stages = _usesRedPeelGuide ? _redPeelStages : _stages;
    final selectedStage = stages[_selectedStage];

    return Column(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.eco_outlined,
                    color: AppColors.freshGreen,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      variety.ripenessSummary,
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.cardAlt.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      checksFirmness
                          ? 'Check both indicators'
                          : showsColourChange
                          ? 'Peel colour can change as it ripens'
                          : 'Typical peel-colour cue',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (checksFirmness)
                      Row(
                        children: [
                          Expanded(
                            child: _RipenessIndicator(
                              icon: Icons.palette_outlined,
                              label: 'Peel colour',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _RipenessIndicator(
                              icon: Icons.touch_app_outlined,
                              label: 'Firmness',
                            ),
                          ),
                        ],
                      )
                    else if (showsColourChange)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _PeelColour(
                            color: const Color(0xFF5B9D4B),
                            label: 'Green',
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              color: AppColors.muted,
                              size: 18,
                            ),
                          ),
                          _PeelColour(color: ripeColour, label: 'Yellowing'),
                        ],
                      )
                    else
                      _PeelColour(
                        color: ripeColour,
                        label:
                            summary.contains('golden')
                                ? 'Golden yellow'
                                : 'Yellow',
                      ),
                    const SizedBox(height: 12),
                    Text(
                      variety.ripenessCue,
                      style: TextStyle(color: AppColors.muted, height: 1.45),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GuideHeading(
                icon: Icons.color_lens_outlined,
                title:
                    _usesRedPeelGuide
                        ? 'Red Dacca 7-stage guide'
                        : 'General 7-stage colour guide',
                color: AppColors.gold,
              ),
              const SizedBox(height: 5),
              Text(
                _usesRedPeelGuide
                    ? 'Tap a colour stage for a Red Dacca visual reference.'
                    : 'Tap a stage to view its peel-colour description.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 84,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: stages.length,
                  itemBuilder: (context, index) {
                    final stage = stages[index];
                    final selected = index == _selectedStage;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _selectedStage = index),
                        child: SizedBox(
                          width: 62,
                          child: Column(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 44,
                                height: 44,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color:
                                        selected
                                            ? AppColors.gold
                                            : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: _StageSwatch(stage: stage),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${index + 1}. ${stage.label}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color:
                                      selected
                                          ? AppColors.gold
                                          : AppColors.muted,
                                  fontSize: 9,
                                  fontWeight:
                                      selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                  height: 1.05,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Container(
                  key: ValueKey(_selectedStage),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cardAlt.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      _StageSwatch(stage: selectedStage, size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Stage ${_selectedStage + 1}: ${selectedStage.detail}',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _usesRedPeelGuide
                    ? 'Illustrative colour sequence, not a standardized Red Dacca scale or an AI ripeness result. Check firmness too.'
                    : 'General colour index reference; local varieties can look different. This is not an AI ripeness result.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GuideHeading(
                icon: Icons.inventory_2_outlined,
                title: 'Storage tips',
                color: AppColors.blue,
              ),
              const SizedBox(height: 12),
              _StorageTip(
                icon: Icons.wb_sunny_outlined,
                title: 'While green',
                detail:
                    'Keep at room temperature, away from direct heat and sunlight.',
                color: AppColors.freshGreen,
              ),
              const _StorageTip(
                icon: Icons.ac_unit,
                title: 'Once ripe',
                detail:
                    'Refrigeration can slow further ripening. The peel may darken while the inside remains usable.',
                color: AppColors.blueAccent,
              ),
              const _StorageTip(
                icon: Icons.compare_arrows,
                title: 'Keep separate',
                detail:
                    'Store away from apples, avocados, and other ripe fruit that can speed up ripening.',
                color: AppColors.goldAccent,
              ),
              const SizedBox(height: 10),
              Text(
                'Sources: USDA Agricultural Marketing Service colour index; University of Nebraska–Lincoln Extension storage guidance; Jessica Gavin, Banana Ripeness Guide (2025).',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BananaRipenessStage {
  const _BananaRipenessStage({
    required this.label,
    required this.detail,
    required this.color,
    this.greenTips = false,
    this.brownFlecks = false,
  });

  final String label;
  final String detail;
  final Color color;
  final bool greenTips;
  final bool brownFlecks;
}

class _StageSwatch extends StatelessWidget {
  const _StageSwatch({required this.stage, this.size = 36});

  final _BananaRipenessStage stage;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: stage.color)),
            if (stage.greenTips) ...[
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: size * 0.24,
                child: ColoredBox(color: const Color(0xFF548D3E)),
              ),
            ],
            if (stage.brownFlecks) ...[
              Positioned(
                left: size * 0.24,
                top: size * 0.25,
                child: _Fleck(size: size * 0.12),
              ),
              Positioned(
                right: size * 0.22,
                top: size * 0.43,
                child: _Fleck(size: size * 0.1),
              ),
              Positioned(
                left: size * 0.43,
                bottom: size * 0.2,
                child: _Fleck(size: size * 0.13),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Fleck extends StatelessWidget {
  const _Fleck({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: Color(0xFF76502C),
      shape: BoxShape.circle,
    ),
  );
}

class _GuideHeading extends StatelessWidget {
  const _GuideHeading({
    required this.icon,
    required this.title,
    required this.color,
  });

  final IconData icon;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: color, size: 19),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    ],
  );
}

class _StorageTip extends StatelessWidget {
  const _StorageTip({
    required this.icon,
    required this.title,
    required this.detail,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                detail,
                style: TextStyle(color: AppColors.muted, height: 1.35),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PeelColour extends StatelessWidget {
  const _PeelColour({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.text.withValues(alpha: 0.3)),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _RipenessIndicator extends StatelessWidget {
  const _RipenessIndicator({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.freshGreen, size: 20),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineInfo extends StatelessWidget {
  const _InlineInfo({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardAlt.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(color: AppColors.muted, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UseTag extends StatelessWidget {
  const _UseTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline,
            color: AppColors.freshGreen,
            size: 17,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
