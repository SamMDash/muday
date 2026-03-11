class PaymentMethodModel {
  final String id;
  final String userId;
  final String type; // 'card', 'bank', 'mobile_money', etc.
  final String cardholderName;
  final String cardNumber; // Last 4 digits only
  final String? expiryMonth;
  final String? expiryYear;
  final String? cardBrand; // visa, mastercard, amex, etc.
  final String? bankName;
  final String? accountNumber; // Last 4 digits only
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  PaymentMethodModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.cardholderName,
    required this.cardNumber,
    this.expiryMonth,
    this.expiryYear,
    this.cardBrand,
    this.bankName,
    this.accountNumber,
    this.isDefault = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PaymentMethodModel.fromJson(Map<String, dynamic> json) {
    return PaymentMethodModel(
      id: json['_id'] ?? json['id'] ?? '',
      userId: json['user'] ?? json['userId'] ?? '',
      type: json['type'] ?? 'card',
      cardholderName: json['cardholderName'] ?? '',
      cardNumber: json['cardNumber'] ?? '',
      expiryMonth: json['expiryMonth'],
      expiryYear: json['expiryYear'],
      cardBrand: json['cardBrand'],
      bankName: json['bankName'],
      accountNumber: json['accountNumber'],
      isDefault: json['isDefault'] ?? false,
      createdAt:
          json['createdAt'] != null
              ? DateTime.parse(json['createdAt'])
              : DateTime.now(),
      updatedAt:
          json['updatedAt'] != null
              ? DateTime.parse(json['updatedAt'])
              : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'cardholderName': cardholderName,
      'cardNumber': cardNumber,
      'expiryMonth': expiryMonth,
      'expiryYear': expiryYear,
      'cardBrand': cardBrand,
      'bankName': bankName,
      'accountNumber': accountNumber,
      'isDefault': isDefault,
    };
  }

  String get maskedNumber {
    if (type == 'card') {
      return '**** **** **** $cardNumber';
    } else if (type == 'bank' && accountNumber != null) {
      return '****$accountNumber';
    }
    return cardNumber;
  }

  String get displayName {
    if (type == 'card' && cardBrand != null) {
      return '${cardBrand!.toUpperCase()} ending in $cardNumber';
    } else if (type == 'bank' && bankName != null) {
      return '$bankName - $maskedNumber';
    }
    return 'Payment method ending in $cardNumber';
  }

  PaymentMethodModel copyWith({
    String? id,
    String? userId,
    String? type,
    String? cardholderName,
    String? cardNumber,
    String? expiryMonth,
    String? expiryYear,
    String? cardBrand,
    String? bankName,
    String? accountNumber,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PaymentMethodModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      cardholderName: cardholderName ?? this.cardholderName,
      cardNumber: cardNumber ?? this.cardNumber,
      expiryMonth: expiryMonth ?? this.expiryMonth,
      expiryYear: expiryYear ?? this.expiryYear,
      cardBrand: cardBrand ?? this.cardBrand,
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
