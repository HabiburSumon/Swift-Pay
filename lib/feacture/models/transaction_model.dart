enum TransactionType {
  send,
  receive,
  topup,
  withdrawal,
  billPayment,
  mobileRecharge,
  qrPayment,
  cashback,
  refund,
}

enum TransactionStatus {
  pending,
  completed,
  failed,
  cancelled,
  processing,
}

class PaymentTransaction {
  final String id;

  final String userId;

  final TransactionType type;

  final double amount;

  final double fee;

  final String currency;

  final TransactionStatus status;

  final DateTime createdAt;

  final String? recipientName;

  final String? recipientAccount;

  final String? senderName;

  final String? senderAccount;

  final String? description;

  final String? category;

  final String? referenceNumber;

  final Map<String, dynamic>? metadata;

  PaymentTransaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    this.fee = 0.0,
    this.currency = 'USD',
    required this.status,
    required this.createdAt,
    this.recipientName,
    this.recipientAccount,
    this.senderName,
    this.senderAccount,
    this.description,
    this.category,
    this.referenceNumber,
    this.metadata,
  });

  factory PaymentTransaction.fromJson(Map<String, dynamic> json) {
    return PaymentTransaction(
      id: json['id'],
      userId: json['userId'],
      type: TransactionType.values.firstWhere(
            (e) => e.toString() == 'TransactionType.${json['type']}',
        orElse: () => TransactionType.send,
      ),
      amount: (json['amount'] as num).toDouble(),
      fee: (json['fee'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] ?? 'USD',
      status: TransactionStatus.values.firstWhere(
            (e) => e.toString() == 'TransactionStatus.${json['status']}',
        orElse: () => TransactionStatus.pending,
      ),
      createdAt: DateTime.parse(json['createdAt']),
      recipientName: json['recipientName'],
      recipientAccount: json['recipientAccount'],
      senderName: json['senderName'],
      senderAccount: json['senderAccount'],
      description: json['description'],
      category: json['category'],
      referenceNumber: json['referenceNumber'],
      metadata: json['metadata'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'type': type.toString().split('.').last,
      'amount': amount,
      'fee': fee,
      'currency': currency,
      'status': status.toString().split('.').last,
      'createdAt': createdAt.toIso8601String(),
      'recipientName': recipientName,
      'recipientAccount': recipientAccount,
      'senderName': senderName,
      'senderAccount': senderAccount,
      'description': description,
      'category': category,
      'referenceNumber': referenceNumber,
      'metadata': metadata,
    };
  }

  String get displayAmount {
    final sign = (type == TransactionType.send ||
        type == TransactionType.withdrawal ||
        type == TransactionType.billPayment ||
        type == TransactionType.mobileRecharge) ? '-' : '+';
    return '$sign\$${amount.toStringAsFixed(2)}';
  }

  String get typeDisplay {
    switch (type) {
      case TransactionType.send:
        return 'Money Sent';
      case TransactionType.receive:
        return 'Money Received';
      case TransactionType.topup:
        return 'Top Up';
      case TransactionType.withdrawal:
        return 'Withdrawal';
      case TransactionType.billPayment:
        return 'Bill Payment';
      case TransactionType.mobileRecharge:
        return 'Mobile Recharge';
      case TransactionType.qrPayment:
        return 'QR Payment';
      case TransactionType.cashback:
        return 'Cashback';
      case TransactionType.refund:
        return 'Refund';
    }
  }

  bool get isDebit {
    return type == TransactionType.send ||
        type == TransactionType.withdrawal ||
        type == TransactionType.billPayment ||
        type == TransactionType.mobileRecharge;
  }
}