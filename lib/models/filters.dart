class Filters {
  final int? maxPrice;
  final String? gender; // MALE / FEMALE
  final bool ac;
  final String? diet; // VEG / NONVEG (mess only)
  final String? sort; // price_asc / price_desc / rating

  const Filters({this.maxPrice, this.gender, this.ac = false, this.diet, this.sort});

  bool get isActive =>
      maxPrice != null || gender != null || ac || diet != null || sort != null;

  Map<String, String> toQuery() => {
        if (maxPrice != null) 'maxPrice': '$maxPrice',
        if (gender != null) 'gender': gender!,
        if (ac) 'ac': 'true',
        if (diet != null) 'diet': diet!,
        if (sort != null) 'sort': sort!,
      };
}
