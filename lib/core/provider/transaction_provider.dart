import 'package:flutter/material.dart';
import 'package:swiftpay_app/feacture/models/transaction_model.dart';
import 'package:uuid/uuid.dart';

import '../../feacture/services/database_service.dart';
import 'wallet_provider.dart';

class TransactionProvider extends ChangeNotifier {
  List<PaymentTransaction> _transactions = [];
  bool _isLoading = false;
  String? _error;

  List<PaymentTransaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final DatabaseService _databaseService = DatabaseService();

  // Load transactions for user
  Future<void> loadTransactions(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _transactions = await _databaseService.getTransactionsByUserId(userId);
      _transactions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load transactions: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // Send money
  Future<bool> sendMoney({
    required String userId,
    required String recipientAccount,
    required String recipientName,
    required double amount,
    String? description,
    required WalletProvider walletProvider,
  }) async {
    try {
      // Check if user can spend
      if (!walletProvider.canSpend(amount)) {
        _error = 'Insufficient balance or limit exceeded';
        notifyListeners();
        return false;
      }

      // Calculate fee (1% of amount, minimum $0.10)
      final fee = (amount * 0.01).clamp(0.10, double.infinity);
      final totalAmount = amount + fee;

      // Deduct from wallet
      final success = await walletProvider.deductMoney(totalAmount);
      if (!success) {
        _error = 'Transaction failed';
        notifyListeners();
        return false;
      }

      // Create transaction record
      final transaction = PaymentTransaction(
        id: const Uuid().v4(),
        userId: userId,
        type: TransactionType.send,
        amount: amount,
        fee: fee,
        status: TransactionStatus.completed,
        createdAt: DateTime.now(),
        recipientName: recipientName,
        recipientAccount: recipientAccount,
        description: description,
        referenceNumber: _generateReferenceNumber(),
      );

      await _databaseService.insertTransaction(transaction);
      _transactions.insert(0, transaction);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Send money failed: $e';
      notifyListeners();
      return false;
    }
  }

  // Receive money
  Future<bool> receiveMoney({
    required String userId,
    required String senderAccount,
    required String senderName,
    required double amount,
    String? description,
    required WalletProvider walletProvider,
  }) async {
    try {
      // Add to wallet
      final success = await walletProvider.addMoney(amount);
      if (!success) {
        _error = 'Transaction failed';
        notifyListeners();
        return false;
      }

      // Create transaction record
      final transaction = PaymentTransaction(
        id: const Uuid().v4(),
        userId: userId,
        type: TransactionType.receive,
        amount: amount,
        fee: 0.0,
        status: TransactionStatus.completed,
        createdAt: DateTime.now(),
        senderName: senderName,
        senderAccount: senderAccount,
        description: description,
        referenceNumber: _generateReferenceNumber(),
      );

      await _databaseService.insertTransaction(transaction);
      _transactions.insert(0, transaction);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Receive money failed: $e';
      notifyListeners();
      return false;
    }
  }

  // Top up wallet
  Future<bool> topUp({
    required String userId,
    required double amount,
    required String cardId,
    required WalletProvider walletProvider,
  }) async {
    try {
      // Add to wallet
      final success = await walletProvider.addMoney(amount);
      if (!success) {
        _error = 'Top up failed';
        notifyListeners();
        return false;
      }

      // Create transaction record
      final transaction = PaymentTransaction(
        id: const Uuid().v4(),
        userId: userId,
        type: TransactionType.topup,
        amount: amount,
        fee: 0.0,
        status: TransactionStatus.completed,
        createdAt: DateTime.now(),
        description: 'Wallet Top Up',
        referenceNumber: _generateReferenceNumber(),
        metadata: {'cardId': cardId},
      );

      await _databaseService.insertTransaction(transaction);
      _transactions.insert(0, transaction);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Top up failed: $e';
      notifyListeners();
      return false;
    }
  }

  // Pay bill
  Future<bool> payBill({
    required String userId,
    required String billType,
    required String billAccount,
    required double amount,
    required WalletProvider walletProvider,
  }) async {
    try {
      // Check if user can spend
      if (!walletProvider.canSpend(amount)) {
        _error = 'Insufficient balance or limit exceeded';
        notifyListeners();
        return false;
      }

      // Deduct from wallet
      final success = await walletProvider.deductMoney(amount);
      if (!success) {
        _error = 'Payment failed';
        notifyListeners();
        return false;
      }

      // Create transaction record
      final transaction = PaymentTransaction(
        id: const Uuid().v4(),
        userId: userId,
        type: TransactionType.billPayment,
        amount: amount,
        fee: 0.0,
        status: TransactionStatus.completed,
        createdAt: DateTime.now(),
        description: '$billType Bill Payment',
        category: billType,
        referenceNumber: _generateReferenceNumber(),
        metadata: {'billAccount': billAccount},
      );

      await _databaseService.insertTransaction(transaction);
      _transactions.insert(0, transaction);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Bill payment failed: $e';
      notifyListeners();
      return false;
    }
  }

  // Mobile recharge
  Future<bool> mobileRecharge({
    required String userId,
    required String phoneNumber,
    required double amount,
    required String operator,
    required WalletProvider walletProvider,
  }) async {
    try {
      if (!walletProvider.canSpend(amount)) {
        _error = 'Insufficient balance or limit exceeded';
        notifyListeners();
        return false;
      }

      final success = await walletProvider.deductMoney(amount);
      if (!success) {
        _error = 'Recharge failed';
        notifyListeners();
        return false;
      }

      final transaction = PaymentTransaction(
        id: const Uuid().v4(),
        userId: userId,
        type: TransactionType.mobileRecharge,
        amount: amount,
        fee: 0.0,
        status: TransactionStatus.completed,
        createdAt: DateTime.now(),
        description: 'Mobile Recharge - $operator',
        category: 'Mobile Recharge',
        referenceNumber: _generateReferenceNumber(),
        metadata: {'phoneNumber': phoneNumber, 'operator': operator},
      );

      await _databaseService.insertTransaction(transaction);
      _transactions.insert(0, transaction);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Mobile recharge failed: $e';
      notifyListeners();
      return false;
    }
  }

  // QR Payment
  Future<bool> qrPayment({
    required String userId,
    required String merchantName,
    required String merchantId,
    required double amount,
    required WalletProvider walletProvider,
  }) async {
    try {
      if (!walletProvider.canSpend(amount)) {
        _error = 'Insufficient balance or limit exceeded';
        notifyListeners();
        return false;
      }

      final success = await walletProvider.deductMoney(amount);
      if (!success) {
        _error = 'Payment failed';
        notifyListeners();
        return false;
      }

      final transaction = PaymentTransaction(
        id: const Uuid().v4(),
        userId: userId,
        type: TransactionType.qrPayment,
        amount: amount,
        fee: 0.0,
        status: TransactionStatus.completed,
        createdAt: DateTime.now(),
        recipientName: merchantName,
        description: 'QR Payment',
        referenceNumber: _generateReferenceNumber(),
        metadata: {'merchantId': merchantId},
      );

      await _databaseService.insertTransaction(transaction);
      _transactions.insert(0, transaction);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'QR payment failed: $e';
      notifyListeners();
      return false;
    }
  }

  // Get transactions by date range
  List<PaymentTransaction> getTransactionsByDateRange(DateTime start, DateTime end) {
    return _transactions.where((t) {
      return t.createdAt.isAfter(start) && t.createdAt.isBefore(end);
    }).toList();
  }

  // Get transactions by type
  List<PaymentTransaction> getTransactionsByType(TransactionType type) {
    return _transactions.where((t) => t.type == type).toList();
  }

  // Get total spent
  double get totalSpent {
    return _transactions
        .where((t) => t.isDebit && t.status == TransactionStatus.completed)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Get total received
  double get totalReceived {
    return _transactions
        .where((t) => !t.isDebit && t.status == TransactionStatus.completed)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  // Generate reference number
  String _generateReferenceNumber() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'SP${timestamp.toString().substring(timestamp.toString().length - 10)}';
  }

  // Get recent transactions
  List<PaymentTransaction> getRecentTransactions({int limit = 10}) {
    return _transactions.take(limit).toList();
  }

  // Search transactions
  List<PaymentTransaction> searchTransactions(String query) {
    final lowerQuery = query.toLowerCase();
    return _transactions.where((t) {
      return t.description?.toLowerCase().contains(lowerQuery) == true ||
          t.recipientName?.toLowerCase().contains(lowerQuery) == true ||
          t.senderName?.toLowerCase().contains(lowerQuery) == true ||
          t.referenceNumber?.toLowerCase().contains(lowerQuery) == true;
    }).toList();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}