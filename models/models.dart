class ListingCard {
  final int id;
  final String type;
  final String name;
  final String city;
  final String areaName;
  final String address;
  final bool verified;
  final double ratingAvg;
  final int ratingCount;
  final int? price;
  final int? availableUnits;
  final double? distanceKm;
  final String? thumbnailUrl;

  ListingCard({
    required this.id,
    required this.type,
    required this.name,
    required this.city,
    required this.areaName,
    required this.address,
    required this.verified,
    required this.ratingAvg,
    required this.ratingCount,
    this.price,
    this.availableUnits,
    this.distanceKm,
    this.thumbnailUrl,
  });

  factory ListingCard.fromJson(Map<String, dynamic> j) => ListingCard(
        id: (j['id'] as num).toInt(),
        type: j['type'] as String,
        name: j['name'] as String,
        city: (j['city'] ?? '') as String,
        areaName: (j['areaName'] ?? '') as String,
        address: (j['address'] ?? '') as String,
        verified: (j['verified'] ?? false) as bool,
        ratingAvg: (j['ratingAvg'] as num?)?.toDouble() ?? 0,
        ratingCount: (j['ratingCount'] as num?)?.toInt() ?? 0,
        price: (j['price'] as num?)?.toInt(),
        availableUnits: (j['availableUnits'] as num?)?.toInt(),
        distanceKm: (j['distanceKm'] as num?)?.toDouble(),
        thumbnailUrl: j['thumbnailUrl'] as String?,
      );
}
