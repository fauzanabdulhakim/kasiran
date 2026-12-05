/// Model untuk mode bisnis
class BusinessMode {
  final String id;
  final String name;
  final String description;
  final String icon;
  final List<String> suggestedCategories;

  BusinessMode({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.suggestedCategories,
  });

  // List mode bisnis yang tersedia
  static List<BusinessMode> getAllModes() {
    return [
      BusinessMode(
        id: 'general',
        name: 'UMKM Umum',
        description: 'Untuk berbagai jenis usaha kecil menengah',
        icon: '🏪',
        suggestedCategories: [
          'Makanan',
          'Minuman',
          'Alat Tulis',
          'Kebutuhan Rumah',
          'Lain-lain',
        ],
      ),
      BusinessMode(
        id: 'food_beverage',
        name: 'Makanan & Minuman',
        description: 'Restoran, cafe, warung makan, kedai kopi',
        icon: '🍽️',
        suggestedCategories: [
          'Makanan Utama',
          'Makanan Ringan',
          'Minuman Dingin',
          'Minuman Panas',
          'Dessert',
          'Paket Hemat',
        ],
      ),
      BusinessMode(
        id: 'retail',
        name: 'Toko Retail',
        description: 'Minimarket, toko kelontong, swalayan',
        icon: '🛒',
        suggestedCategories: [
          'Makanan & Minuman',
          'Kebutuhan Harian',
          'Peralatan Rumah',
          'Kesehatan',
          'Alat Tulis',
          'Lain-lain',
        ],
      ),
      BusinessMode(
        id: 'fashion',
        name: 'Fashion & Pakaian',
        description: 'Toko baju, sepatu, aksesoris',
        icon: '👕',
        suggestedCategories: [
          'Pakaian Pria',
          'Pakaian Wanita',
          'Pakaian Anak',
          'Sepatu',
          'Tas',
          'Aksesoris',
        ],
      ),
      BusinessMode(
        id: 'electronics',
        name: 'Elektronik',
        description: 'Toko HP, komputer, elektronik',
        icon: '📱',
        suggestedCategories: [
          'Handphone',
          'Laptop & Komputer',
          'Aksesoris HP',
          'Audio',
          'Elektronik Rumah',
          'Lain-lain',
        ],
      ),
    ];
  }

  static BusinessMode? getById(String id) {
    try {
      return getAllModes().firstWhere((mode) => mode.id == id);
    } catch (e) {
      return null;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'icon': icon,
      'suggestedCategories': suggestedCategories,
    };
  }

  factory BusinessMode.fromJson(Map<String, dynamic> json) {
    return BusinessMode(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      icon: json['icon'],
      suggestedCategories: List<String>.from(json['suggestedCategories']),
    );
  }
}
