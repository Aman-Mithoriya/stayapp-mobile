import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/auth_store.dart';
import '../config.dart';
import '../models/filters.dart';
import '../models/models.dart';
import '../utils/format.dart';
import 'bundle_screen.dart';
import 'compare_screen.dart';
import 'filter_sheet.dart';
import 'listing_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _cities = ['Kota', 'Jaipur'];
  static const _types = <String, String?>{
    'All': null,
    'Hostel': 'HOSTEL',
    'Library': 'LIBRARY',
    'Mess': 'MESS',
  };

  String _city = 'Kota';
  String? _type;
  Filters _filters = const Filters();
  bool _loading = true;
  String? _error;
  List<ListingCard> _items = [];

  /// Listings picked for comparison: id -> type (insertion ordered).
  final Map<int, String> _selected = <int, String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final query = <String, String>{
        'city': _city,
        if (_type != null) 'type': _type!,
        ..._filters.toQuery(),
      };
      final data = await ApiClient.get('/listings', query: query) as Map<String, dynamic>;
      final items = (data['items'] as List)
          .map((e) => ListingCard.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) setState(() => _items = items);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _toggle(ListingCard c) {
    if (_selected.containsKey(c.id)) {
      setState(() => _selected.remove(c.id));
      return;
    }
    if (_selected.isNotEmpty && _selected.values.first != c.type) {
      _snack('Compare works for the same type only');
      return;
    }
    if (_selected.length >= 3) {
      _snack('You can compare up to 3 listings');
      return;
    }
    setState(() => _selected[c.id] = c.type);
  }

  Future<void> _openFilters() async {
    final result = await showFilterSheet(context, _filters);
    if (result == null || !mounted) return;
    setState(() {
      _filters = result;
      _selected.clear();
    });
    _load();
  }

  void _openCompare() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CompareScreen(ids: _selected.keys.toList()),
    ));
  }

  void _openBundle() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => BundleScreen(city: _city),
    ));
  }

  AppBar _appBar() {
    if (_selected.isNotEmpty) {
      return AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => setState(_selected.clear),
        ),
        title: Text('${_selected.length} selected'),
        actions: [
          TextButton(
            onPressed: _selected.length >= 2 ? _openCompare : null,
            child: const Text('Compare'),
          ),
        ],
      );
    }
    return AppBar(
      title: Text(AppConfig.appName),
      actions: [
        IconButton(
          tooltip: 'Filters',
          icon: Icon(_filters.isActive ? Icons.filter_alt : Icons.filter_alt_outlined),
          onPressed: _openFilters,
        ),
        IconButton(
          tooltip: 'Build a combo',
          icon: const Icon(Icons.dashboard_customize_outlined),
          onPressed: _openBundle,
        ),
        IconButton(
          tooltip: 'Log out',
          icon: const Icon(Icons.logout),
          onPressed: () => AuthStore.clear(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar(),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: [
                for (final c in _cities)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: _city == c,
                      onSelected: (_) {
                        setState(() {
                          _city = c;
                          _selected.clear();
                        });
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Row(
              children: [
                for (final entry in _types.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(entry.key),
                      selected: _type == entry.value,
                      onSelected: (_) {
                        setState(() {
                          _type = entry.value;
                          _selected.clear();
                        });
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _load(silent: true),
        child: ListView(
          children: const [
            SizedBox(height: 120),
            Center(child: Text('No listings match these filters')),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _items.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8, left: 4),
              child: Text(
                _selected.isEmpty
                    ? 'Tip: long-press a card to compare (2 or 3 of the same type)'
                    : 'Tap more cards to add, up to 3',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            );
          }
          final item = _items[i - 1];
          return _ListingTile(
            item: item,
            selected: _selected.containsKey(item.id),
            onTap: () {
              if (_selected.isNotEmpty) {
                _toggle(item);
              } else {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ListingDetailScreen(id: item.id, title: item.name),
                ));
              }
            },
            onLongPress: () => _toggle(item),
          );
        },
      ),
    );
  }
}

class _ListingTile extends StatelessWidget {
  final ListingCard item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _ListingTile({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  IconData get _icon {
    switch (item.type) {
      case 'LIBRARY':
        return Icons.local_library;
      case 'MESS':
        return Icons.restaurant;
      default:
        return Icons.hotel;
    }
  }

  String? get _availability {
    final n = item.availableUnits;
    if (n == null) return null;
    if (n == 0) return 'Full';
    return item.type == 'HOSTEL' ? '$n beds left' : '$n seats left';
  }

  Widget _leading(ThemeData theme) {
    final avatar = CircleAvatar(
      backgroundColor:
          selected ? theme.colorScheme.primary : theme.colorScheme.primaryContainer,
      child: Icon(
        selected ? Icons.check : _icon,
        color: selected ? theme.colorScheme.onPrimary : theme.colorScheme.onPrimaryContainer,
      ),
    );
    final url = item.thumbnailUrl;
    if (url == null || selected) return avatar;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        AppConfig.mediaUrl(url),
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => avatar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final availability = _availability;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: selected ? theme.colorScheme.primaryContainer : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _leading(theme),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(item.name,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis),
                        ),
                        if (item.verified) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.verified, size: 18, color: Colors.green.shade700),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${prettyType(item.type)} · ${item.areaName}, ${item.city}',
                        style: theme.textTheme.bodySmall),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (item.price != null)
                          Text('${inr(item.price!)}/mo',
                              style: theme.textTheme.titleSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.bold)),
                        if (item.price != null && availability != null) const Text('  ·  '),
                        if (availability != null)
                          Text(availability,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: availability == 'Full' ? theme.colorScheme.error : null)),
                      ],
                    ),
                    if (item.ratingCount > 0) ...[
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.star, size: 16, color: Colors.amber),
                        Text(' ${item.ratingAvg.toStringAsFixed(1)} (${item.ratingCount})',
                            style: theme.textTheme.bodySmall),
                      ]),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
