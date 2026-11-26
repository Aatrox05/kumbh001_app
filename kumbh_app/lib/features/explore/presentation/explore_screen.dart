import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import 'package:kumbh_app/app/providers.dart';
import '../data/place_model.dart';
import '../../common/common_widgets.dart';
import 'place_detail_screen.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();

  // Category labels – kept here so the chip builder can use them;
  // they are intentionally in English to match the DB category column values.
  final List<String> _categories = [
    'All',
    'Ghats',
    'Temples',
    'Parking',
    'Hotels',
    'Restaurants',
    'Help Centers',
  ];

  // FIX: local favourites set (toggle per session)
  final Set<int> _favourites = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchController.text = ref.read(placesSearchQueryProvider);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ── helpers ───────────────────────────────────────────────────────────────

  /// Returns true when any filter is non-default, so the badge shows.
  bool _hasActiveFilters(WidgetRef ref) {
    final cat = ref.watch(placesSelectedCategoryProvider);
    final crowd = ref.watch(placesCrowdFilterProvider);
    final verified = ref.watch(placesVerifiedOnlyProvider);
    return cat != 'All' || crowd != 'All' || !verified;
  }

  String _localizedCategory(AppLocalizations l10n, String cat) {
    switch (cat.toLowerCase()) {
      case 'all':
        return l10n.categoryAll;
      case 'ghats':
      case 'ghat':
        return l10n.categoryGhats;
      case 'temples':
      case 'temple':
        return l10n.categoryTemples;
      case 'parking':
        return l10n.categoryParking;
      case 'hotels':
        return l10n.categoryHotels;
      case 'restaurants':
        return l10n.categoryRestaurants;
      case 'help centers':
        return l10n.categoryHelpCenters;
      default:
        return cat;
    }
  }

  String _localizedCrowd(AppLocalizations l10n, String level) {
    switch (level.toLowerCase()) {
      case 'all':
        return l10n.categoryAll;
      case 'low':
        return l10n.crowdLow;
      case 'medium':
        return l10n.crowdMedium;
      case 'high':
        return l10n.crowdHigh;
      default:
        return level;
    }
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final placesAsync = ref.watch(placesListProvider);
    final selectedCategory = ref.watch(placesSelectedCategoryProvider);
    final hasFilters = _hasActiveFilters(ref);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF6E9),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero banner ─────────────────────────────────────────────
            Stack(
              children: [
                SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const SmartImage(
                        source: 'assets/images/ghat_dawn.jpg',
                        fit: BoxFit.cover,
                      ),
                      Container(color: Colors.black.withValues(alpha: 0.4)),
                    ],
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const CircleAvatar(
                            backgroundColor: Colors.white,
                            child: Icon(Icons.arrow_back, color: Colors.black),
                          ),
                        ),
                        const SizedBox(height: 40),
                        // Updated heading to match design spec
                        Text(
                          l10n.explorePlacesTitle,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.explorePlacesSubtitle,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // ── Search bar (overlaps hero) ──────────────────────────────
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      ref.read(placesSearchQueryProvider.notifier).state = val;
                    },
                    decoration: InputDecoration(
                      hintText: l10n.searchPlacesOrServices,
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      // FIX: clear button appears when text is present
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.close,
                                  color: Colors.grey, size: 18),
                              tooltip: l10n.clearSearch,
                              onPressed: () {
                                _searchController.clear();
                                ref
                                    .read(placesSearchQueryProvider.notifier)
                                    .state = '';
                                setState(() {});
                              },
                            ),
                          // FIX: filter icon shows orange badge dot when filters active
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              IconButton(
                                icon: Icon(
                                  Icons.tune,
                                  color: hasFilters
                                      ? const Color(0xFFEA7A1A)
                                      : Colors.grey,
                                ),
                                tooltip: l10n.filters,
                                onPressed: () => _openFilterSheet(context, ref),
                              ),
                              if (hasFilters)
                                const Positioned(
                                  right: 10,
                                  top: 10,
                                  child: CircleAvatar(
                                    radius: 4,
                                    backgroundColor: Color(0xFFEA7A1A),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onSubmitted: (_) => setState(() {}),
                  ),
                ),
              ),
            ),

            // ── Category chips ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.popularLocations,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final cat in _categories)
                          _buildCategoryChip(
                            _localizedCategory(l10n, cat),
                            selectedCategory == cat,
                            () {
                              ref
                                  .read(placesSelectedCategoryProvider.notifier)
                                  .state = cat;
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Places grid ─────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: placesAsync.when(
                  data: (places) {
                    // Temporary UI preview mode – show three hard‑coded places when the real data is empty.
                    const bool previewMode = true;
                    final List<Place> displayPlaces = (places.isEmpty && previewMode)
                        ? [
                            Place(
                              id: 1001,
                              name: 'Trimbakeshwar Temple',
                              imageUrl: 'assets/images/event_sample.jpg',
                              distanceKm: 12,
                              crowdLevel: 'Low',
                              category: 'Temple',
                              description: 'Ancient temple on the banks of the Godavari, a major pilgrimage site.',
                              latitude: 0.0,
                              longitude: 0.0,
                            ),
                            Place(
                              id: 1002,
                              name: 'Ramkund',
                              imageUrl: 'assets/images/ghat_dawn.jpg',
                              distanceKm: 3,
                              crowdLevel: 'Medium',
                              category: 'Ghat',
                              description: 'Historic ghat on the Godavari River in Panchavati.',
                              latitude: 0.0,
                              longitude: 0.0,
                            ),
                            Place(
                              id: 1003,
                              name: 'Sula Vineyards',
                              imageUrl: 'assets/images/event_sample.jpg',
                              distanceKm: 15,
                              crowdLevel: 'High',
                              category: 'Places',
                              description: 'Scenic vineyard offering tours and tastings.',
                              latitude: 0.0,
                              longitude: 0.0,
                            ),
                          ]
                        : places;
                    if (displayPlaces.isEmpty) {
                      return SizedBox(
                        key: ValueKey('places_empty_${places.hashCode}'),
                        height: 220,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.search_off,
                                  size: 64, color: Colors.orange.shade200),
                              const SizedBox(height: 12),
                              Text(
                                l10n.noPlacesMatch,
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.tryAdjustingFilters,
                                style: const TextStyle(
                                  color: Colors.black38,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return GridView.builder(
                      key: ValueKey('places_grid_${displayPlaces.length}_${displayPlaces.hashCode}'),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: displayPlaces.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.75,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                      ),
                      itemBuilder: (context, idx) {
                        final p = displayPlaces[idx];
                        return _buildPlaceCard(p);
                      },
                    );
                  },
                  loading: () => SizedBox(
                    key: UniqueKey(),
                    child: _buildSkeletonGrid(),
                  ),
                  error: (err, stack) => SizedBox(
                    key: UniqueKey(),
                    height: 150,
                    child: Center(child: Text('Error: $err')),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Best Delicacies section ─────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.bestDelicacies,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // FIX: viewAll now tappable
                  GestureDetector(
                    onTap: () => ref
                        .read(placesSelectedCategoryProvider.notifier)
                        .state = 'Restaurants',
                    child: Text(
                      l10n.viewAll,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFEA7A1A),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Best Delicacies — horizontal scroll of restaurant place cards
            SizedBox(
              height: 220,
              child: FutureBuilder<List<Place>>(
                future: ref
                    .read(placeRepositoryProvider)
                    .getPlaces(category: 'RESTAURANTS'),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final items = snap.data ?? [];
                  if (items.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Card(
                        elevation: 3,
                        shadowColor: Colors.black12,
                        color: const Color(0xFFFFF3E0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(
                              color: Color(0xFFEA7A1A), width: 0.8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFE0B2),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.restaurant_menu,
                                    color: Color(0xFFEA7A1A), size: 40),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  l10n.foodDataSyncing,
                                  style: const TextStyle(
                                      fontSize: 13, color: Colors.black54),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, idx) {
                      final p = items[idx];
                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => PlaceDetailScreen(place: p)),
                        ),
                        child: Container(
                          width: 160,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: const [
                              BoxShadow(
                                  color: Colors.black12,
                                  blurRadius: 4,
                                  offset: Offset(0, 2))
                            ],
                            border: Border.all(
                                color: const Color(0xFFEA7A1A)
                                    .withValues(alpha: 0.4)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(15)),
                                child: SmartImage(
                                  source: p.imageUrl,
                                  height: 110,
                                  width: 160,
                                  fit: BoxFit.cover,
                                  provenance: p.imageUrl.startsWith('http')
                                      ? ImageProvenance.networkVerified
                                      : ImageProvenance.assetVerified,
                                  fallback:
                                      const PlaceImageFallback(isFood: true),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Color(0xFFEA7A1A),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(Icons.location_on_outlined,
                                            size: 11, color: Colors.green),
                                        const SizedBox(width: 2),
                                        Expanded(
                                          child: Text(
                                            p.description,
                                            style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.black54),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  // ── Category chip ──────────────────────────────────────────────────────────

  Widget _buildCategoryChip(String label, bool isSelected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: ShapeDecoration(
            color: isSelected ? const Color(0xFFEA7A1A) : const Color(0xFFF6E9E9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: isSelected ? Colors.transparent : const Color(0xFFEA7A1A).withValues(alpha: 0.4),
              ),
            ),
            shadows: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF333333),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  // ── Place card ────────────────────────────────────────────────────────────

  Widget _buildPlaceCard(Place p) {
    final l10n = AppLocalizations.of(context)!;
    final isFav = _favourites.contains(p.id);

    return GestureDetector(
      // FIX: tapping the card now navigates to PlaceDetailScreen
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PlaceDetailScreen(place: p),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(16)),
                    child: SmartImage(
                      source: p.imageUrl,
                      provenance: p.imageUrl.startsWith('http')
                          ? ImageProvenance.networkVerified
                          : ImageProvenance.assetVerified,
                    ),
                  ),
                  // FIX: functional favourite toggle
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isFav) {
                            _favourites.remove(p.id);
                          } else {
                            _favourites.add(p.id);
                          }
                        });
                      },
                      child: CircleAvatar(
                        backgroundColor:
                            isFav ? Colors.red.shade400 : Colors.white30,
                        radius: 14,
                        child: Icon(
                          isFav ? Icons.favorite : Icons.favorite_border,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  // FIX: verified badge on card
                  const Positioned(
                    top: 8,
                    left: 8,
                    child: _VerifiedBadge(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Color(0xFFEA7A1A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 12, color: Colors.green),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          p.category,
                          style: const TextStyle(
                              fontSize: 11, color: Colors.black54),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (p.crowdLevel.toLowerCase() != 'unknown') ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.speed,
                          size: 12,
                          color: _crowdIconColor(p.crowdLevel),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${l10n.crowdLabel}: ${_localizedCrowd(l10n, p.crowdLevel)}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _crowdIconColor(p.crowdLevel),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (p.distanceKm > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${p.distanceKm.toStringAsFixed(1)} ${l10n.kmAway}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.blue,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _crowdIconColor(String level) {
    switch (level.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.red;
      default:
        return Colors.amber;
    }
  }

  // ── Filter bottom sheet ────────────────────────────────────────────────────

  void _openFilterSheet(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        String tempCategory = ref.read(placesSelectedCategoryProvider);
        String tempCrowd = ref.read(placesCrowdFilterProvider);
        bool tempVerifiedOnly = ref.read(placesVerifiedOnlyProvider);

        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filterCategories = [
              'All',
              ..._categories.where((c) => c != 'All')
            ];
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.filters,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),

                  // Category
                  const SizedBox(height: 8),
                  Text(
                    l10n.categoryLabel,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: filterCategories.map((cat) {
                      final selected = cat == tempCategory;
                      return ChoiceChip(
                        label: Text(_localizedCategory(l10n, cat)),
                        selected: selected,
                        selectedColor: const Color(0xFFFF8A65),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : Colors.black87,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (_) =>
                            setSheetState(() => tempCategory = cat),
                      );
                    }).toList(),
                  ),

                  // Crowd Level
                  const SizedBox(height: 16),
                  Text(
                    l10n.crowdLevelLabel,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['All', 'Low', 'Medium', 'High'].map((level) {
                      final selected = level == tempCrowd;
                      return ChoiceChip(
                        label: Text(_localizedCrowd(l10n, level)),
                        selected: selected,
                        selectedColor: const Color(0xFFFF8A65),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : Colors.black87,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (_) =>
                            setSheetState(() => tempCrowd = level),
                      );
                    }).toList(),
                  ),

                  // Verified only toggle
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Checkbox(
                        value: tempVerifiedOnly,
                        onChanged: (v) =>
                            setSheetState(() => tempVerifiedOnly = v ?? false),
                        activeColor: const Color(0xFFEA7A1A),
                      ),
                      Text(l10n.showVerifiedOnly),
                    ],
                  ),

                  // Action buttons
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          // FIX: clear correctly resets to defaults
                          onPressed: () {
                            ref
                                .read(placesSelectedCategoryProvider.notifier)
                                .state = 'All';
                            ref.read(placesCrowdFilterProvider.notifier).state =
                                'All';
                            ref
                                .read(placesVerifiedOnlyProvider.notifier)
                                .state = false; // unchecked = no filter
                            Navigator.pop(sheetContext);
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFEA7A1A)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(
                            l10n.clearFilters,
                            style: const TextStyle(
                                color: Color(0xFFEA7A1A),
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            ref
                                .read(placesSelectedCategoryProvider.notifier)
                                .state = tempCategory;
                            ref.read(placesCrowdFilterProvider.notifier).state =
                                tempCrowd;
                            ref
                                .read(placesVerifiedOnlyProvider.notifier)
                                .state = tempVerifiedOnly;
                            Navigator.pop(sheetContext);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEA7A1A),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          child: Text(
                            l10n.apply,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSkeletonGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 4,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
      ),
      itemBuilder: (context, idx) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.orange.shade50.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.orange.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100.withValues(alpha: 0.5),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 12, width: 80, color: Colors.orange.shade100),
                    const SizedBox(height: 6),
                    Container(height: 10, width: 50, color: Colors.orange.shade50),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Verified badge widget ──────────────────────────────────────────────────────

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.green.shade600,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified, size: 10, color: Colors.white),
          const SizedBox(width: 2),
          Text(
            l10n.verified,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
