import 'dart:async';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import '../models/animal.dart';
import '../models/collection.dart';
import '../models/stats.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/page_transitions.dart';
import '../widgets/animal_card.dart';
import 'animal_detail_screen.dart';

const Map<String, String> _categoryLabels = {
  'mammal': 'Mammifères',
  'bird': 'Oiseaux',
  'reptile': 'Reptiles',
  'amphibian': 'Amphibiens',
  'fish': 'Poissons',
  'insect': 'Insectes',
  'arachnid': 'Arachnides',
  'mollusk': 'Mollusques',
};

/// Identifiant de l'onglet "Hors catalogue" (animaux capturés hors du catalogue du pays,
/// ex: un lion vu au zoo). Ce n'est pas une vraie catégorie.
const String _offCatalogTab = '__off';

enum _Ownership { all, owned, missing }

class CollectionScreen extends StatefulWidget {
  final String countryCode;
  final ValueChanged<String> onCountryChanged;

  /// Change quand l'utilisateur revient sur l'onglet : force un rechargement
  /// (une capture a pu être faite entre-temps).
  final int refreshToken;

  const CollectionScreen({
    super.key,
    required this.countryCode,
    required this.onCountryChanged,
    this.refreshToken = 0,
  });

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<Country> _countries = [];
  CollectionSummary? _summary;
  bool _summaryFailed = false;

  String _query = ''; // recherche appliquée (après debounce)
  _Ownership _ownership = _Ownership.all;

  /// Incrémenté pour forcer les grilles à se recharger depuis la page 1.
  int _generation = 0;

  /// Un onglet par catégorie présente dans le pays ; `null` = onglet "Tous".
  List<String?> _tabCategories = [null];
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabCategories.length, vsync: this);
    _loadCountries();
    _loadSummary();
  }

  @override
  void didUpdateWidget(CollectionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.countryCode != widget.countryCode ||
        oldWidget.refreshToken != widget.refreshToken) {
      _generation++;
      _loadSummary();
      // Une capture a pu ouvrir un nouveau pays (espèce en commun) : on relit la liste.
      if (oldWidget.refreshToken != widget.refreshToken) _loadCountries();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCountries() async {
    try {
      final countries = await _apiService.fetchCountries();
      if (mounted) setState(() => _countries = countries);
    } catch (_) {
      // silencieux : le sélecteur reste juste indisponible si ça échoue
    }
  }

  Future<void> _loadSummary() async {
    final country = widget.countryCode;
    try {
      final summary = await _apiService.fetchSummary(country);
      if (!mounted || country != widget.countryCode) return;

      final nextTabs = <String?>[
        null,
        ..._categoryLabels.keys.where(summary.categories.containsKey),
        if (summary.offCatalog > 0) _offCatalogTab,
      ];

      setState(() {
        _summary = summary;
        _summaryFailed = false;
        if (!listEquals(nextTabs, _tabCategories)) {
          final previous = _tabCategories[_tabController.index];
          final keep = nextTabs.indexOf(previous);
          _tabCategories = nextTabs;
          _tabController.dispose();
          _tabController = TabController(
            length: nextTabs.length,
            vsync: this,
            initialIndex: keep < 0 ? 0 : keep,
          );
        }
      });
    } catch (_) {
      if (mounted) setState(() => _summaryFailed = true);
    }
  }

  void _onSearchChanged(String value) {
    setState(() {}); // met à jour la croix d'effacement
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted && value != _query) setState(() => _query = value);
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  void _setOwnership(_Ownership value) => setState(() => _ownership = value);

  String get _ownershipParam => switch (_ownership) {
        _Ownership.all => 'all',
        _Ownership.owned => 'owned',
        _Ownership.missing => 'missing',
      };

  @override
  Widget build(BuildContext context) {
    return GameBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildHeader(),
              _buildSearchBar(),
              _buildTabBar(),
              _buildOwnershipFilters(),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_summary == null) {
      if (_summaryFailed) {
        return _ErrorRetry(
          message: 'Impossible de charger le bestiaire.',
          onRetry: () {
            setState(() => _summaryFailed = false);
            _loadSummary();
          },
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    return TabBarView(
      controller: _tabController,
      children: [
        for (final category in _tabCategories)
          _AnimalGrid(
            key: ValueKey(
              '${widget.countryCode}|${category ?? 'all'}|$_ownershipParam|$_query|$_generation',
            ),
            countryCode: widget.countryCode,
            category: category == _offCatalogTab ? null : category,
            offCatalog: category == _offCatalogTab,
            owned: _ownershipParam,
            query: _query,
          ),
      ],
    );
  }

  /// En-tête : titre, sélecteur de pays et jauge de progression du bestiaire.
  Widget _buildHeader() {
    final captured = _summary?.captured ?? 0;
    final total = _summary?.total ?? 0;
    final progress = total == 0 ? 0.0 : captured / total;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Bestiaire', style: gameHeading(size: 32))),
              if (_countries.isNotEmpty) _buildCountrySelector(),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kSurfaceBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [kAccent, kAccentAlt]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('$captured / $total', style: gameHeading(size: 15, color: kAccent)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCountrySelector() {
    return PopupMenuButton<String>(
      onSelected: widget.onCountryChanged,
      itemBuilder: (context) => _countries
          .map((c) => PopupMenuItem(
                value: c.code,
                child: Text(c.name, style: const TextStyle(color: Colors.white)),
              ))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kAccent.withValues(alpha: 0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.public, size: 16, color: kAccent),
            const SizedBox(width: 6),
            Text(widget.countryCode, style: gameHeading(size: 15)),
            const Icon(Icons.expand_more, size: 18, color: Colors.white70),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: color),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        style: const TextStyle(color: Colors.white),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Rechercher parmi mes animaux découverts…',
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded, color: kAccent),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white54),
                  onPressed: _clearSearch,
                ),
          filled: true,
          fillColor: kSurface,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          enabledBorder: border(kSurfaceBorder),
          focusedBorder: border(kAccent),
        ),
      ),
    );
  }

  /// Onglets de catégories (Tous, Mammifères, Oiseaux...) avec le compteur capturés/total.
  Widget _buildTabBar() {
    return TabBar(
      controller: _tabController,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      dividerColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        gradient: const LinearGradient(colors: [kAccent, kAccentAlt]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: kAccent.withValues(alpha: 0.4), blurRadius: 10)],
      ),
      labelColor: Colors.black87,
      unselectedLabelColor: Colors.white70,
      labelStyle: gameHeading(size: 14),
      unselectedLabelStyle: gameHeading(size: 14),
      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      tabs: [
        for (final category in _tabCategories) _buildTab(category),
      ],
    );
  }

  Widget _buildTab(String? category) {
    final summary = _summary;
    final isOffCatalog = category == _offCatalogTab;

    final IconData icon;
    final String label;
    final String? counter;

    if (isOffCatalog) {
      icon = Icons.travel_explore_rounded;
      label = 'Hors catalogue';
      counter = summary == null ? null : '${summary.offCatalog}';
    } else if (category == null) {
      icon = Icons.apps_rounded;
      label = 'Tous';
      counter = summary == null ? null : '${summary.captured}/${summary.total}';
    } else {
      final progress = summary?.categories[category];
      icon = categoryIcon(category);
      label = _categoryLabels[category] ?? category;
      counter = progress == null ? null : '${progress.captured}/${progress.total}';
    }

    return Tab(
      height: 38,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16),
            const SizedBox(width: 6),
            Text(label),
            if (counter != null) ...[
              const SizedBox(width: 6),
              // Pas de couleur explicite : le texte reprend celle de l'onglet (actif/inactif).
              Opacity(
                opacity: 0.7,
                child: Text(
                  counter,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Filtre possédé / manquant.
  Widget _buildOwnershipFilters() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          _FilterPill(
            label: 'Tous',
            icon: Icons.filter_list_rounded,
            selected: _ownership == _Ownership.all,
            onTap: () => _setOwnership(_Ownership.all),
          ),
          _FilterPill(
            label: 'Possédés',
            icon: Icons.check_circle_rounded,
            selected: _ownership == _Ownership.owned,
            onTap: () => _setOwnership(_Ownership.owned),
          ),
          _FilterPill(
            label: 'Manquants',
            icon: Icons.lock_rounded,
            selected: _ownership == _Ownership.missing,
            onTap: () => _setOwnership(_Ownership.missing),
          ),
        ],
      ),
    );
  }
}

/// Grille d'une catégorie : charge les animaux page par page au fil du défilement.
class _AnimalGrid extends StatefulWidget {
  final String countryCode;
  final String? category;
  final bool offCatalog;
  final String owned;
  final String query;

  const _AnimalGrid({
    super.key,
    required this.countryCode,
    required this.category,
    required this.offCatalog,
    required this.owned,
    required this.query,
  });

  @override
  State<_AnimalGrid> createState() => _AnimalGridState();
}

class _AnimalGridState extends State<_AnimalGrid> with AutomaticKeepAliveClientMixin {
  static const int _pageSize = 60;

  final ApiService _apiService = ApiService();
  final ScrollController _scrollController = ScrollController();

  final List<Animal> _animals = [];
  int _nextPage = 1;
  bool _hasMore = true;
  bool _loading = false;
  bool _failed = false;

  @override
  bool get wantKeepAlive => true; // garde le défilement quand on change d'onglet

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadMore();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 800) _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _failed = false;
    });

    try {
      final page = await _apiService.fetchAnimalsPage(
        countryCode: widget.countryCode,
        category: widget.category,
        offCatalog: widget.offCatalog,
        owned: widget.owned,
        query: widget.query,
        page: _nextPage,
        limit: _pageSize,
      );
      if (!mounted) return;

      setState(() {
        _animals.addAll(page.animals);
        _hasMore = page.hasMore;
        _nextPage++;
        _loading = false;
      });

      // Si la page ne remplit pas l'écran, on enchaîne avec la suivante.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _hasMore &&
            _scrollController.hasClients &&
            _scrollController.position.maxScrollExtent <= 0) {
          _loadMore();
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // requis par AutomaticKeepAliveClientMixin

    if (_animals.isEmpty) {
      if (_loading) return const Center(child: CircularProgressIndicator());
      if (_failed) {
        return _ErrorRetry(message: 'Chargement impossible.', onRetry: _loadMore);
      }
      final searching = widget.query.trim().isNotEmpty;
      final IconData icon;
      final String title;
      final String text;
      if (searching) {
        icon = Icons.search_off_rounded;
        title = 'Aucun résultat';
        text = 'Aucun animal découvert ne correspond à « ${widget.query.trim()} ». '
            'La recherche ne porte que sur les animaux que tu as capturés.';
      } else if (widget.owned == 'owned') {
        icon = Icons.camera_alt_rounded;
        title = 'Rien de capturé ici';
        text = 'Prends un animal en photo avec l\'onglet Capturer pour remplir cette page.';
      } else if (widget.owned == 'missing') {
        icon = Icons.emoji_events_rounded;
        title = 'Bravo, tout est découvert !';
        text = 'Tu as capturé tous les animaux de cette sélection.';
      } else {
        icon = Icons.pets_rounded;
        title = 'Aucun animal à afficher';
        text = 'Essaie une autre catégorie ou un autre pays.';
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: kAccent),
              const SizedBox(height: 12),
              Text(title, style: gameHeading(size: 18)),
              const SizedBox(height: 6),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 13)),
            ],
          ),
        ),
      );
    }

    return CustomScrollView(
      controller: _scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.82,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final animal = _animals[index];
                return AnimalCard(
                  animal: animal,
                  index: index,
                  onTap: () {
                    Navigator.push(context, fadeScaleRoute(AnimalDetailScreen(animal: animal)));
                  },
                );
              },
              childCount: _animals.length,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator()
                  : (_failed
                      ? TextButton(onPressed: _loadMore, child: const Text('Réessayer'))
                      : const SizedBox.shrink()),
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorRetry({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, style: const TextStyle(color: Colors.white54)),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? kGold : kSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? kGold : kSurfaceBorder),
            boxShadow: selected
                ? [BoxShadow(color: kGold.withValues(alpha: 0.4), blurRadius: 10)]
                : const [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: selected ? Colors.black87 : Colors.white54),
              const SizedBox(width: 6),
              Text(
                label,
                style: gameHeading(size: 14, color: selected ? Colors.black87 : Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
