import 'package:flutter/material.dart';

import '../models/filters.dart';

Future<Filters?> showFilterSheet(BuildContext context, Filters current) {
  return showModalBottomSheet<Filters>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _FilterSheet(initial: current),
  );
}

class _FilterSheet extends StatefulWidget {
  final Filters initial;
  const _FilterSheet({required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  int? _maxPrice;
  String? _gender;
  bool _ac = false;
  String? _diet;
  String? _sort;

  @override
  void initState() {
    super.initState();
    _maxPrice = widget.initial.maxPrice;
    _gender = widget.initial.gender;
    _ac = widget.initial.ac;
    _diet = widget.initial.diet;
    _sort = widget.initial.sort;
  }

  Widget _choice<T>(Map<String, T?> options, T? selected, void Function(T?) onPick) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final e in options.entries)
          ChoiceChip(
            label: Text(e.key),
            selected: selected == e.value,
            onSelected: (_) => setState(() => onPick(e.value)),
          ),
      ],
    );
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filters', style: Theme.of(context).textTheme.titleLarge),
            _title('Max monthly price'),
            _choice<int>(
              <String, int?>{
                'Any': null,
                '₹1,000': 1000,
                '₹3,000': 3000,
                '₹5,000': 5000,
                '₹8,000': 8000,
                '₹12,000': 12000,
              },
              _maxPrice,
              (v) => _maxPrice = v,
            ),
            _title('For'),
            _choice<String>(
              <String, String?>{'Any': null, 'Boys': 'MALE', 'Girls': 'FEMALE'},
              _gender,
              (v) => _gender = v,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('AC only'),
              subtitle: const Text('Hostels with an AC room, AC libraries'),
              value: _ac,
              onChanged: (v) => setState(() => _ac = v),
            ),
            _title('Diet (mess only, hides hostels and libraries)'),
            _choice<String>(
              <String, String?>{'Any': null, 'Veg': 'VEG', 'Non-veg': 'NONVEG'},
              _diet,
              (v) => _diet = v,
            ),
            _title('Sort by'),
            _choice<String>(
              <String, String?>{
                'Default': null,
                'Price: low to high': 'price_asc',
                'Price: high to low': 'price_desc',
                'Rating': 'rating',
              },
              _sort,
              (v) => _sort = v,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, const Filters()),
                    child: const Text('Clear all'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      Filters(maxPrice: _maxPrice, gender: _gender, ac: _ac, diet: _diet, sort: _sort),
                    ),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
