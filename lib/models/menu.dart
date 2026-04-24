// lib/models/menu.dart

class DailyMenu {
  final String id;
  final String date;
  final String mainDish;
  final String side;
  final String dessert;
  final double price;
  final bool isAvailable;
  final String availableFrom;

  DailyMenu({
    required this.id,
    required this.date,
    required this.mainDish,
    required this.side,
    required this.dessert,
    required this.price,
    required this.isAvailable,
    this.availableFrom = '10:00',
  });

  factory DailyMenu.fromJson(Map<String, dynamic> json) => DailyMenu(
        id: json['id'] as String? ?? '',
        date: json['date'] as String? ?? '',
        mainDish: json['mainDish'] as String? ?? '',
        side: json['side'] as String? ?? '',
        dessert: json['dessert'] as String? ?? '',
        price: (json['price'] as num?)?.toDouble() ?? 2.0,
        isAvailable: json['isAvailable'] as bool? ?? true,
        availableFrom: json['availableFrom'] as String? ?? '10:00',
      );

  static DailyMenu get sample => DailyMenu(
        id: 'menu_demo',
        date: DateTime.now().toIso8601String().substring(0, 10),
        mainDish: 'Couscous agneau aux légumes',
        side: 'Salade fraîche + pain',
        dessert: 'Yaourt + fruit de saison',
        price: 2.0,
        isAvailable: true,
        availableFrom: '10:00',
      );
}

class Reservation {
  final String id;
  final String studentId;
  final String menuId;
  final String date;
  final String type;
  final String status;
  final DateTime createdAt;

  Reservation({
    required this.id,
    required this.studentId,
    required this.menuId,
    required this.date,
    required this.type,
    required this.status,
    required this.createdAt,
  });

  factory Reservation.fromJson(Map<String, dynamic> json) => Reservation(
        id: json['id'] as String? ?? '',
        studentId: json['studentId'] as String? ?? '',
        menuId: json['menuId'] as String? ?? '',
        date: json['date'] as String? ?? '',
        type: json['type'] as String? ?? 'sur_place',
        status: json['status'] as String? ?? 'confirmed',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}
