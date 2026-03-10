class Wallet {
  final String id;

  final String userId;

  final double balance;

  final String currency;

  final bool isActive;

  final DateTime lastUpdated;

  final double dailyLimit;

  final double monthlyLimit;

  final double totalSpentToday;

  final double totalSpentThisMonth;

  final List<String> linkedCards;

  final List<String> linkedBankAccounts;

  Wallet({
    required this.id,
    required this.userId,
    this.balance = 0.0,
    this.currency = 'USD',
    this.isActive = true,
    required this.lastUpdated,
    this.dailyLimit = 5000.0,
    this.monthlyLimit = 50000.0,
    this.totalSpentToday = 0.0,
    this.totalSpentThisMonth = 0.0,
    this.linkedCards = const [],
    this.linkedBankAccounts = const [],
  });

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: json['id'],
      userId: json['userId'],
      balance: (json['balance'] as num).toDouble(),
      currency: json['currency'] ?? 'USD',
      isActive: (json['isActive'] is int) ? json['isActive'] == 1 : (json['isActive'] ?? true),
      lastUpdated: DateTime.parse(json['lastUpdated']),
      dailyLimit: (json['dailyLimit'] as num?)?.toDouble() ?? 5000.0,
      monthlyLimit: (json['monthlyLimit'] as num?)?.toDouble() ?? 50000.0,
      totalSpentToday: (json['totalSpentToday'] as num?)?.toDouble() ?? 0.0,
      totalSpentThisMonth: (json['totalSpentThisMonth'] as num?)?.toDouble() ?? 0.0,
      linkedCards: List<String>.from(json['linkedCards'] ?? []),
      linkedBankAccounts: List<String>.from(json['linkedBankAccounts'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'balance': balance,
      'currency': currency,
      'isActive': isActive ? 1 : 0,
      'lastUpdated': lastUpdated.toIso8601String(),
      'dailyLimit': dailyLimit,
      'monthlyLimit': monthlyLimit,
      'totalSpentToday': totalSpentToday,
      'totalSpentThisMonth': totalSpentThisMonth,
      'linkedCards': linkedCards,
      'linkedBankAccounts': linkedBankAccounts,
    };
  }

  Wallet copyWith({
    String? id,
    String? userId,
    double? balance,
    String? currency,
    bool? isActive,
    DateTime? lastUpdated,
    double? dailyLimit,
    double? monthlyLimit,
    double? totalSpentToday,
    double? totalSpentThisMonth,
    List<String>? linkedCards,
    List<String>? linkedBankAccounts,
  }) {
    return Wallet(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      balance: balance ?? this.balance,
      currency: currency ?? this.currency,
      isActive: isActive ?? this.isActive,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      dailyLimit: dailyLimit ?? this.dailyLimit,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      totalSpentToday: totalSpentToday ?? this.totalSpentToday,
      totalSpentThisMonth: totalSpentThisMonth ?? this.totalSpentThisMonth,
      linkedCards: linkedCards ?? this.linkedCards,
      linkedBankAccounts: linkedBankAccounts ?? this.linkedBankAccounts,
    );
  }

  String get formattedBalance {
    return '\$$currency ${balance.toStringAsFixed(2)}';
  }

  double get remainingDailyLimit {
    return dailyLimit - totalSpentToday;
  }

  double get remainingMonthlyLimit {
    return monthlyLimit - totalSpentThisMonth;
  }

  bool canSpend(double amount) {
    return balance >= amount &&
        (totalSpentToday + amount) <= dailyLimit &&
        (totalSpentThisMonth + amount) <= monthlyLimit;
  }
}

class BankCard {
  final String id;

  final String userId;

  final String cardNumber; // Last 4 digits only

  final String cardHolderName;

  final String expiryDate;

  final String cardType; // Visa, Mastercard, etc.

  final bool isPrimary;

  final String? nickname;

  BankCard({
    required this.id,
    required this.userId,
    required this.cardNumber,
    required this.cardHolderName,
    required this.expiryDate,
    required this.cardType,
    this.isPrimary = false,
    this.nickname,
  });

  factory BankCard.fromJson(Map<String, dynamic> json) {
    return BankCard(
      id: json['id'],
      userId: json['userId'],
      cardNumber: json['cardNumber'],
      cardHolderName: json['cardHolderName'],
      expiryDate: json['expiryDate'],
      cardType: json['cardType'],
      isPrimary: (json['isPrimary'] is int) ? json['isPrimary'] == 1 : (json['isPrimary'] ?? false),
      nickname: json['nickname'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'cardNumber': cardNumber,
      'cardHolderName': cardHolderName,
      'expiryDate': expiryDate,
      'cardType': cardType,
      'isPrimary': isPrimary ? 1 : 0,
      'nickname': nickname,
    };
  }

  String get maskedCardNumber {
    return '**** **** **** $cardNumber';
  }
}