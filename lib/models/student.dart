// lib/models/student.dart

class Student {
  final String id;
  final String rfidUid;
  final String fullName;
  final String studentId;
  final String studentClass; // renommé pour éviter conflit avec le mot-clé 'class'
  final double balance;
  final bool isCardValid;
  final String avatarUrl;

  Student({
    required this.id,
    required this.rfidUid,
    required this.fullName,
    required this.studentId,
    required this.studentClass,
    required this.balance,
    required this.isCardValid,
    this.avatarUrl = '',
  });

  factory Student.fromJson(Map<String, dynamic> json) => Student(
        id: json['id'] as String? ?? '',
        rfidUid: json['rfidUid'] as String? ?? '',
        fullName: json['fullName'] as String? ?? '',
        studentId: json['studentId'] as String? ?? '',
        studentClass: (json['class'] as String?) ?? (json['studentClass'] as String?) ?? '',
        balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
        isCardValid: json['isCardValid'] as bool? ?? false,
        avatarUrl: json['avatarUrl'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'rfidUid': rfidUid,
        'fullName': fullName,
        'studentId': studentId,
        'class': studentClass,
        'balance': balance,
        'isCardValid': isCardValid,
        'avatarUrl': avatarUrl,
      };

  Student copyWith({double? balance, bool? isCardValid}) => Student(
        id: id,
        rfidUid: rfidUid,
        fullName: fullName,
        studentId: studentId,
        studentClass: studentClass,
        balance: balance ?? this.balance,
        isCardValid: isCardValid ?? this.isCardValid,
        avatarUrl: avatarUrl,
      );

  String get initials {
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return fullName.isNotEmpty ? fullName[0].toUpperCase() : '?';
  }
}

class MealHistory {
  final String id;
  final String studentId;
  final String menuName;
  final String type; // 'sur_place' | 'emporter'
  final double amount;
  final double balanceBefore;
  final double balanceAfter;
  final DateTime dateTime;

  MealHistory({
    required this.id,
    required this.studentId,
    required this.menuName,
    required this.type,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.dateTime,
  });

  factory MealHistory.fromJson(Map<String, dynamic> json) => MealHistory(
        id: json['id'] as String? ?? '',
        studentId: json['studentId'] as String? ?? '',
        menuName: json['menuName'] as String? ?? '',
        type: json['type'] as String? ?? 'sur_place',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        balanceBefore: (json['balanceBefore'] as num?)?.toDouble() ?? 0.0,
        balanceAfter: (json['balanceAfter'] as num?)?.toDouble() ?? 0.0,
        dateTime: DateTime.tryParse(json['dateTime'] as String? ?? '') ?? DateTime.now(),
      );

  bool get isSurPlace => type == 'sur_place';
}
