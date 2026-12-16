import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../utils/format.dart';

class ListingDetailScreen extends StatefulWidget {
  final int id;
  final String title;
  const ListingDetailScreen({super.key, required this.id, required this.title});

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _d;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiClient.get('/listings/${widget.id}') as Map<String, dynamic>;
      if (mounted) setState(() => _d = data);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: const Text('Retry')),
                    ]),
                  ),
                )
              : _content(context, _d!),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> d) {
    final theme = Theme.of(context);
    final type = d['type'] as String;
    final price = (d['startingPrice'] as num?)?.toInt();
    final verified = d['verifiedBadge'] == true;
    final media = (d['media'] as List? ?? []).map((e) => (e as Map).cast<String, dynamic>()).toList();
    final byTeam = media.any((m) => m['takenByTeam'] == true);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (media.isNotEmpty) ...[
          _Gallery(urls: media.map((m) => AppConfig.mediaUrl(m['url'] as String)).toList()),
          if (byTeam)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                Icon(Icons.verified, size: 16, color: Colors.green.shade700),
                const SizedBox(width: 4),
                Text('Photos taken by our team', style: theme.textTheme.bodySmall),
              ]),
            ),
          const SizedBox(height: 16),
        ],
        Row(children: [
          Expanded(
            child: Text(d['name'] as String,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          ),
          if (verified) Icon(Icons.verified, color: Colors.green.shade700),
        ]),
        const SizedBox(height: 4),
        Text('${prettyType(type)} · ${d['areaName'] ?? ''}, ${d['city'] ?? ''}',
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text((d['address'] ?? '') as String, style: theme.textTheme.bodySmall),
        if (price != null) ...[
          const SizedBox(height: 12),
          Text(type == 'HOSTEL' ? 'Starting from ${inr(price)}/month' : '${inr(price)}/month',
              style: theme.textTheme.titleLarge
                  ?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
        ],
        if ((d['description'] ?? '').toString().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(d['description'] as String),
        ],
        const Divider(height: 32),
        if (type == 'HOSTEL') ..._hostel(theme, d),
        if (type == 'LIBRARY') ..._library(theme, d),
        if (type == 'MESS') ..._mess(theme, d),
        if ((d['contactPhone'] ?? '').toString().isNotEmpty) ...[
          const Divider(height: 32),
          _kv('Contact', '+91 ${d['contactPhone']}'),
        ],
      ],
    );
  }

  Map<String, dynamic> _map(dynamic v) =>
      v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  List<Widget> _hostel(ThemeData theme, Map<String, dynamic> d) {
    final h = _map(d['hostel']);
    final rooms = (d['roomTypes'] as List? ?? []).map((e) => _map(e)).toList();
    return [
      Text('Hostel details', style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      _kv('For', h['genderAllowed'] == null ? 'Anyone' : _cap(h['genderAllowed'] as String)),
      _kv('Food included', yesNo(h['foodIncluded'] as bool?)),
      if (h['entryCurfew'] != null) _kv('Entry curfew', _hhmm(h['entryCurfew'] as String)),
      _kv('CCTV', yesNo(h['hasCctv'] as bool?)),
      _kv('Warden', yesNo(h['hasWarden'] as bool?)),
      if (h['securityDeposit'] != null)
        _kv('Security deposit', inr((h['securityDeposit'] as num).toInt())),
      if ((h['rules'] ?? '').toString().isNotEmpty) _kv('Rules', h['rules'] as String),
      const SizedBox(height: 16),
      Text('Rooms', style: theme.textTheme.titleMedium),
      const SizedBox(height: 4),
      for (final r in rooms)
        Card(
          child: ListTile(
            title: Text((r['label'] ?? '${r['sharing']}-sharing') as String),
            subtitle: Text('${r['isAc'] == true ? 'AC' : 'Non-AC'} · '
                '${r['availableBeds']} of ${r['totalBeds']} beds free'),
            trailing: Text('${inr((r['monthlyRent'] as num).toInt())}/mo',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          ),
        ),
    ];
  }

  List<Widget> _library(ThemeData theme, Map<String, dynamic> d) {
    final l = _map(d['library']);
    return [
      Text('Library details', style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      _kv('Monthly fee', inr((l['monthlyFee'] as num).toInt())),
      if (l['seatType'] != null) _kv('Seat type', _cap(l['seatType'] as String)),
      if (l['totalSeats'] != null)
        _kv('Seats', '${l['availableSeats']} free of ${l['totalSeats']}'),
      _kv('Open 24x7', yesNo(l['is24x7'] as bool?)),
      if (l['is24x7'] != true && l['openTime'] != null && l['closeTime'] != null)
        _kv('Timings', '${_hhmm(l['openTime'] as String)} to ${_hhmm(l['closeTime'] as String)}'),
      _kv('AC', yesNo(l['isAc'] as bool?)),
      _kv('Charging points', yesNo(l['hasCharging'] as bool?)),
      if (l['genderAllowed'] != null) _kv('For', _cap(l['genderAllowed'] as String)),
    ];
  }

  List<Widget> _mess(ThemeData theme, Map<String, dynamic> d) {
    final m = _map(d['mess']);
    return [
      Text('Mess details', style: theme.textTheme.titleMedium),
      const SizedBox(height: 8),
      _kv('Monthly price', inr((m['monthlyPrice'] as num).toInt())),
      if (m['diet'] != null) _kv('Diet', _cap(m['diet'] as String)),
      if (m['mealsPerDay'] != null) _kv('Meals per day', '${m['mealsPerDay']}'),
      if (m['trialMealPrice'] != null)
        _kv('Trial meal', inr((m['trialMealPrice'] as num).toInt())),
      _kv('Home delivery', yesNo(m['homeDelivery'] as bool?)),
    ];
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 130, child: Text(k, style: const TextStyle(color: Colors.grey))),
            Expanded(child: Text(v)),
          ],
        ),
      );

  String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).toLowerCase();

  /// "22:30:00" -> "22:30"
  String _hhmm(String t) => t.length >= 5 ? t.substring(0, 5) : t;
}


/// Swipeable photo strip with a small 1/3 counter.
class _Gallery extends StatefulWidget {
  final List<String> urls;
  const _Gallery({required this.urls});

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 220,
        child: Stack(
          children: [
            PageView.builder(
              itemCount: widget.urls.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => Image.network(
                widget.urls[i],
                fit: BoxFit.cover,
                width: double.infinity,
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : const Center(child: CircularProgressIndicator()),
                errorBuilder: (context, error, stack) => Container(
                  color: Colors.grey.shade300,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image_outlined, size: 40),
                ),
              ),
            ),
            if (widget.urls.length > 1)
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('${_index + 1}/${widget.urls.length}',
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
