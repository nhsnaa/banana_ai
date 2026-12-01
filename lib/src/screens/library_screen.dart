// Searchable list of the banana varieties described in banana_data.dart.
import 'package:flutter/material.dart';

import '../data/banana_data.dart';
import '../models/banana_variety.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';
import 'variety_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _filter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = _query.trim().toLowerCase();
    final varieties = bananaVarieties.where((variety) {
      final matchesQuery = normalizedQuery.isEmpty ||
          variety.name.toLowerCase().contains(normalizedQuery) ||
          variety.scientificName.toLowerCase().contains(normalizedQuery) ||
          variety.category.toLowerCase().contains(normalizedQuery) ||
          variety.commonUses.join(' ').toLowerCase().contains(normalizedQuery);
      final matchesFilter = _filter == 'All' ||
          variety.category.toLowerCase().contains(_filter.toLowerCase());
      return matchesQuery && matchesFilter;
    }).toList();
    final isBrowsingAll = normalizedQuery.isEmpty && _filter == 'All';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          Text(
            'Variety Library',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 3),
          Text(
            'Selected Malaysian banana varieties',
            style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Search banana varieties...',
              prefixIcon: Icon(Icons.search),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_query.isNotEmpty)
                    IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        setState(() {
                          _query = '';
                          _searchController.clear();
                        });
                      },
                      icon: Icon(Icons.close),
                    ),
                  PopupMenuButton<String>(
                    tooltip: 'Filter varieties',
                    icon: Icon(
                      Icons.filter_list,
                      color: _filter == 'All' ? AppColors.muted : AppColors.gold,
                    ),
                    onSelected: (value) => setState(() => _filter = value),
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'All', child: Text('All varieties')),
                      PopupMenuItem(value: 'Dessert', child: Text('Dessert bananas')),
                      PopupMenuItem(value: 'Cooking', child: Text('Cooking bananas')),
                      PopupMenuItem(value: 'Commercial', child: Text('Commercial bananas')),
                    ],
                  ),
                ],
              ),
              filled: true,
              fillColor: AppColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _StatChip(icon: Icons.inventory_2, value: '5 varieties')),
              SizedBox(width: 10),
              Expanded(child: _StatChip(icon: Icons.place, value: 'Malaysia')),
            ],
          ),
          if (isBrowsingAll) ...[
            SectionTitle(title: 'Featured Variety'),
            AppCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 220,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        bananaVarieties.firstWhere(
                          (variety) => variety.name == 'Pisang Mas',
                        ).imageAsset,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        // Decode at display size: the source PNG is 940x1674 and
                        // costs ~6 MB in RAM if decoded at full resolution.
                        cacheWidth: 760,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0x00000000),
                              AppColors.background.withValues(alpha: 0.8),
                            ],
                            stops: [0.25, 1],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'FEATURED VARIETY',
                                    style: TextStyle(
                                      color: AppColors.gold,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Pisang Mas',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    'Small, sweet Malaysian dessert banana',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 8),
                            IconButton.filled(
                              tooltip: 'Explore Pisang Mas',
                              onPressed: () {
                                final featured = bananaVarieties.firstWhere(
                                  (variety) => variety.name == 'Pisang Mas',
                                );
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => VarietyDetailScreen(variety: featured),
                                  ),
                                );
                              },
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.gold,
                                foregroundColor: AppColors.background,
                              ),
                              icon: Icon(Icons.arrow_forward),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          SectionTitle(title: isBrowsingAll ? 'All Varieties' : '${varieties.length} Results'),
          if (varieties.isEmpty)
            _EmptyLibrary()
          else
            ...varieties.map((variety) => _VarietyTile(variety: variety)),
        ],
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.all(22),
      child: Column(
        children: [
          Icon(Icons.search_off, color: AppColors.gold, size: 36),
          SizedBox(height: 10),
          Text(
            'No varieties found',
            style: TextStyle(color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w900),
          ),
          SizedBox(height: 5),
          Text(
            'Try a different name, category, or use.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.gold, size: 18),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _VarietyTile extends StatelessWidget {
  const _VarietyTile({required this.variety});

  final BananaVariety variety;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => VarietyDetailScreen(variety: variety),
            ),
          );
        },
        child: Row(
          children: [
            Container(
              width: 82,
              height: 82,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: variety.color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.asset(
                variety.imageAsset,
                fit: BoxFit.cover,
                cacheWidth: 200,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.eco,
                  color: variety.color,
                  size: 38,
                ),
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    variety.name,
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    variety.scientificName,
                    style: TextStyle(color: AppColors.muted),
                  ),
                  SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _TinyTag(variety.category),
                      _TinyTag(variety.length),
                      _TinyTag('Curated guide'),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.gold),
          ],
        ),
      ),
    );
  }
}

class _TinyTag extends StatelessWidget {
  const _TinyTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: AppColors.mint, fontSize: 11),
      ),
    );
  }
}
