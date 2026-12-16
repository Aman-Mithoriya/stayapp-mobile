import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../models/models.dart';
import '../utils/format.dart';

class BundleScreen extends StatefulWidget {
  final String city;
  const BundleScreen({super.key, required this.city});

  @override
  State<BundleScreen> createState() => _BundleScreenState();
}

/// Wrapper so "None" (card == null) can be told apart from the sheet being dismissed (null).
class _Pick {
  final ListingCard? card;
  const _Pick(this.card);
}

class _BundleScreenState extends State<BundleScreen> {
  bool _loading = true;
  String? _error;

  List<ListingCard> _hostels = [];
  List<ListingCard> _libraries = [];
  List<ListingCard> _messes = [];

  ListingCard? _hostel;
  ListingCard? _library;
  ListingCard? _mess;

  List<Map<String, dynamic>> _rooms = [];
  int? _roomTypeId; // null = cheapest room

  Map<String, dynamic>? _quote;
  String? _quoteError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<List<ListingCard>> _fetch(String type) async {
    final data = await ApiClient.get('/listings',
        query: {'city': widget.city, 'type': type, 'size': '50'}) as Map<String, dynamic>;
    return (data['items'] as List)
        .map((e) => ListingCard.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Future.wait([_fetch('HOSTEL'), _fetch('LIBRARY'), _fetch('MESS')]);
      if (mounted) {
        setState(() {
          _hostels = r[0];
          _libraries = r[1];
          _messes = r[2];
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _sub(ListingCard c) {
    final price = c.price == null ? '-' : inr(c.price!);
    return '$price/mo · ${c.areaName}';
  }

  Future<_Pick?> _pickListing(String title, List<ListingCard> items, ListingCard? current) {
    return showModalBottomSheet<_Pick>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(title, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            ListTile(
              title: const Text('None'),
              trailing: current == null ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(ctx, const _Pick(null)),
            ),
            for (final c in items)
              ListTile(
                title: Text(c.name),
                subtitle: Text(_sub(c)),
                trailing: current?.id == c.id ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, _Pick(c)),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _chooseHostel() async {
    final p = await _pickListing('Choose a hostel / PG', _hostels, _hostel);
    if (p == null || !mounted) return;
    setState(() {
      _hostel = p.card;
      _rooms = [];
      _roomTypeId = null;
    });
    if (p.card != null) {
      await _loadRooms(p.card!.id);
    }
    await _requote();
  }

  Future<void> _chooseLibrary() async {
    final p = await _pickListing('Choose a library', _libraries, _library);
    if (p == null || !mounted) return;
    setState(() => _library = p.card);
    await _requote();
  }

  Future<void> _chooseMess() async {
    final p = await _pickListing('Choose a mess', _messes, _mess);
    if (p == null || !mounted) return;
    setState(() => _mess = p.card);
    await _requote();
  }

  Future<void> _loadRooms(int hostelId) async {
    try {
      final d = await ApiClient.get('/listings/$hostelId') as Map<String, dynamic>;
      final rooms =
          (d['roomTypes'] as List? ?? []).map((e) => (e as Map).cast<String, dynamic>()).toList();
      if (mounted) setState(() => _rooms = rooms);
    } on ApiException {
      if (mounted) setState(() => _rooms = []);
    }
  }

  String _roomText(Map<String, dynamic> r) {
    final label = r['label'] ?? '${r['sharing']}-sharing';
    return '$label · ${inr((r['monthlyRent'] as num).toInt())}';
  }

  String get _currentRoomText {
    if (_rooms.isEmpty) return 'Cheapest room';
    if (_roomTypeId == null) return '${_roomText(_rooms.first)} (cheapest)';
    final match = _rooms.where((r) => (r['id'] as num).toInt() == _roomTypeId);
    return match.isEmpty ? 'Cheapest room' : _roomText(match.first);
  }

  Future<void> _chooseRoom() async {
    final id = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Choose a room type', style: Theme.of(ctx).textTheme.titleMedium),
            ),
            ListTile(
              title: const Text('Cheapest (default)'),
              trailing: _roomTypeId == null ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(ctx, -1),
            ),
            for (final r in _rooms)
              ListTile(
                title: Text(_roomText(r)),
                subtitle: Text('${r['isAc'] == true ? 'AC' : 'Non-AC'} · ${r['availableBeds']} beds free'),
                trailing: _roomTypeId == (r['id'] as num).toInt() ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(ctx, (r['id'] as num).toInt()),
              ),
          ],
        ),
      ),
    );
    if (id == null || !mounted) return;
    setState(() => _roomTypeId = id == -1 ? null : id);
    await _requote();
  }

  Map<String, dynamic> get _requestBody => {
        'hostelId': _hostel?.id,
        'libraryId': _library?.id,
        'messId': _mess?.id,
        'hostelRoomTypeId': _hostel == null ? null : _roomTypeId,
      };

  Future<void> _requote() async {
    if (_hostel == null && _library == null && _mess == null) {
      setState(() {
        _quote = null;
        _quoteError = null;
      });
      return;
    }
    try {
      final data = await ApiClient.post('/bundles/price', body: _requestBody)
          as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _quote = data;
          _quoteError = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _quote = null;
          _quoteError = e.message;
        });
      }
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiClient.post('/bundles', body: _requestBody);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Combo saved')));
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Build your combo · ${widget.city}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _loadAll, child: const Text('Retry')),
                    ]),
                  ),
                )
              : _content(context),
    );
  }

  Widget _slot(IconData icon, String label, ListingCard? chosen, VoidCallback onTap) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        subtitle: Text(chosen == null ? 'Tap to choose' : '${chosen.name} · ${_sub(chosen)}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _content(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text('Pick a hostel, library and mess to see your total monthly cost.',
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        _slot(Icons.hotel, 'Hostel / PG', _hostel, _chooseHostel),
        if (_hostel != null && _rooms.length > 1)
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.bed_outlined),
                title: const Text('Room type'),
                subtitle: Text(_currentRoomText),
                trailing: const Icon(Icons.chevron_right),
                onTap: _chooseRoom,
              ),
            ),
          ),
        _slot(Icons.local_library, 'Library', _library, _chooseLibrary),
        _slot(Icons.restaurant, 'Mess', _mess, _chooseMess),
        const SizedBox(height: 8),
        if (_quoteError != null)
          Text(_quoteError!, style: TextStyle(color: theme.colorScheme.error)),
        if (_quote != null) _quoteCard(theme),
        if (_quote != null) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text(_saving ? 'Saving...' : 'Save this combo'),
          ),
        ],
      ],
    );
  }

  Widget _quoteCard(ThemeData theme) {
    final q = _quote!;
    final lines = (q['lines'] as List).map((e) => (e as Map).cast<String, dynamic>()).toList();
    final total = (q['totalMonthlyCost'] as num).toInt();

    final extras = <Widget>[];
    if (q['hostelToLibraryKm'] != null) {
      extras.add(_info('Hostel to library',
          '${q['hostelToLibraryKm']} km · about ${q['hostelToLibraryWalkMinutes']} min walk'));
    }
    if (q['hostelToMessKm'] != null) {
      extras.add(_info('Hostel to mess',
          '${q['hostelToMessKm']} km · about ${q['hostelToMessWalkMinutes']} min walk'));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l['name'] as String,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text('${l['plan']}', style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Text(inr((l['monthlyCost'] as num).toInt())),
                  ],
                ),
              ),
            const Divider(height: 24),
            Row(
              children: [
                Text('Total per month', style: theme.textTheme.titleMedium),
                const Spacer(),
                Text(inr(total),
                    style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
              ],
            ),
            if (extras.isNotEmpty) const SizedBox(height: 8),
            ...extras,
            const SizedBox(height: 8),
            Text('Distances are straight-line estimates. Security deposit is extra.',
                style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _info(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 120, child: Text(label, style: const TextStyle(color: Colors.grey))),
            Expanded(child: Text(value)),
          ],
        ),
      );
}
