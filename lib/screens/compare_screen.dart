import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../utils/format.dart';

class CompareScreen extends StatefulWidget {
  final List<int> ids;
  const CompareScreen({super.key, required this.ids});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _Row {
  final String label;
  final List<String> values;
  const _Row(this.label, this.values);
}

class _CompareScreenState extends State<CompareScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  int? _cheapestId;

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
      final data = await ApiClient.post('/compare', body: {'listingIds': widget.ids})
          as Map<String, dynamic>;
      final items =
          (data['items'] as List).map((e) => (e as Map).cast<String, dynamic>()).toList();
      final cheapest = (data['cheapestListingId'] as num?)?.toInt();
      if (mounted) {
        setState(() {
          _items = items;
          _cheapestId = cheapest;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compare')),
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
              : _table(context),
    );
  }

  Widget _table(BuildContext context) {
    final theme = Theme.of(context);
    final rows = _rows(_items.first['type'] as String);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Table(
          columnWidths: <int, TableColumnWidth>{
            0: const FixedColumnWidth(105),
            for (var i = 1; i <= _items.length; i++) i: const FixedColumnWidth(165),
          },
          border: TableBorder(horizontalInside: BorderSide(color: Colors.grey.shade300)),
          defaultVerticalAlignment: TableCellVerticalAlignment.top,
          children: [
            TableRow(children: [
              const SizedBox.shrink(),
              for (final item in _items) _header(theme, item),
            ]),
            for (final r in rows)
              TableRow(children: [
                _cell(r.label, label: true),
                for (final v in r.values) _cell(v),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _header(ThemeData theme, Map<String, dynamic> item) {
    final isCheapest = _cheapestId != null && (item['id'] as num).toInt() == _cheapestId;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Flexible(
              child: Text(item['name'] as String,
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            ),
            if (item['verifiedBadge'] == true) ...[
              const SizedBox(width: 4),
              Icon(Icons.verified, size: 16, color: Colors.green.shade700),
            ],
          ]),
          Text('${item['areaName'] ?? ''}', style: theme.textTheme.bodySmall),
          if (isCheapest)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('Cheapest',
                  style: TextStyle(fontSize: 12, color: Colors.green.shade900)),
            ),
        ],
      ),
    );
  }

  Widget _cell(String text, {bool label = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Text(text,
            style: label ? const TextStyle(color: Colors.grey) : null),
      );

  // ---------- rows per type ----------

  Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

  List<String> _col(String Function(Map<String, dynamic> item) f) => _items.map(f).toList();

  String _price(dynamic v) => v == null ? '-' : '${inr((v as num).toInt())}/mo';
  String _text(dynamic v) => (v == null || v.toString().isEmpty) ? '-' : v.toString();
  String _cap(dynamic v) {
    if (v == null) return '-';
    final s = v.toString();
    return s.isEmpty ? '-' : s[0].toUpperCase() + s.substring(1).toLowerCase();
  }

  String _hhmm(dynamic v) {
    if (v == null) return '-';
    final s = v.toString();
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  String _rooms(Map<String, dynamic> item) {
    final rooms = (item['roomTypes'] as List? ?? []).map((e) => _m(e)).toList();
    if (rooms.isEmpty) return '-';
    final lines = <String>[];
    for (final r in rooms) {
      final label = r['label'] ?? '${r['sharing']}-sharing';
      final rent = inr((r['monthlyRent'] as num).toInt());
      lines.add('$label\n$rent · ${r['availableBeds']} free');
    }
    return lines.join('\n\n');
  }

  List<_Row> _rows(String type) {
    switch (type) {
      case 'HOSTEL':
        return [
          _Row('Starts at', _col((i) => _price(i['startingPrice']))),
          _Row('For', _col((i) => i['hostel'] == null || _m(i['hostel'])['genderAllowed'] == null
              ? 'Anyone'
              : _cap(_m(i['hostel'])['genderAllowed']))),
          _Row('Food included', _col((i) => yesNo(_m(i['hostel'])['foodIncluded'] as bool?))),
          _Row('Curfew', _col((i) => _hhmm(_m(i['hostel'])['entryCurfew']))),
          _Row('CCTV', _col((i) => yesNo(_m(i['hostel'])['hasCctv'] as bool?))),
          _Row('Warden', _col((i) => yesNo(_m(i['hostel'])['hasWarden'] as bool?))),
          _Row('Deposit', _col((i) {
            final d = _m(i['hostel'])['securityDeposit'];
            return d == null ? '-' : inr((d as num).toInt());
          })),
          _Row('Rooms', _col(_rooms)),
        ];
      case 'LIBRARY':
        return [
          _Row('Monthly fee', _col((i) => _price(_m(i['library'])['monthlyFee']))),
          _Row('Seat type', _col((i) => _cap(_m(i['library'])['seatType']))),
          _Row('Seats free', _col((i) {
            final l = _m(i['library']);
            return l['totalSeats'] == null ? '-' : '${l['availableSeats']} of ${l['totalSeats']}';
          })),
          _Row('Timings', _col((i) {
            final l = _m(i['library']);
            if (l['is24x7'] == true) return 'Open 24x7';
            return '${_hhmm(l['openTime'])} to ${_hhmm(l['closeTime'])}';
          })),
          _Row('AC', _col((i) => yesNo(_m(i['library'])['isAc'] as bool?))),
          _Row('Charging', _col((i) => yesNo(_m(i['library'])['hasCharging'] as bool?))),
        ];
      case 'MESS':
        return [
          _Row('Monthly price', _col((i) => _price(_m(i['mess'])['monthlyPrice']))),
          _Row('Diet', _col((i) => _cap(_m(i['mess'])['diet']))),
          _Row('Meals per day', _col((i) => _text(_m(i['mess'])['mealsPerDay']))),
          _Row('Trial meal', _col((i) {
            final t = _m(i['mess'])['trialMealPrice'];
            return t == null ? '-' : inr((t as num).toInt());
          })),
          _Row('Home delivery', _col((i) => yesNo(_m(i['mess'])['homeDelivery'] as bool?))),
        ];
      default:
        return [_Row('Starts at', _col((i) => _price(i['startingPrice'])))];
    }
  }
}
