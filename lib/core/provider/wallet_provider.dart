import 'package:flutter/material.dart';
import 'package:swiftpay_app/feacture/models/wallet_model.dart';
import 'package:uuid/uuid.dart';

import '../../feacture/services/database_service.dart';


class WalletProvider extends ChangeNotifier {
  Wallet? _wallet;
  List<BankCard> _cards = [];
  bool _isLoading = false;
  String? _error;

  Wallet? get wallet => _wallet;
  List<BankCard> get cards => _cards;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final DatabaseService _databaseService = DatabaseService();

  // Initialize wallet for user
  Future<void> initializeWallet(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Check if wallet exists
      Wallet? existingWallet = await _databaseService.getWalletByUserId(userId);

      if (existingWallet == null) {
        // Create new wallet
        final wallet = Wallet(
          id: const Uuid().v4(),
          userId: userId,
          balance: 0.0,
          lastUpdated: DateTime.now(),
        );

        await _databaseService.insertWallet(wallet);
        _wallet = wallet;
      } else {
        _wallet = existingWallet;
      }

      // Load cards
      await loadCards(userId);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to initialize wallet: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add money to wallet
  Future<bool> addMoney(double amount) async {
    if (_wallet == null) return false;

    try {
      final updatedWallet = _wallet!.copyWith(
        balance: _wallet!.balance + amount,
        lastUpdated: DateTime.now(),
      );

      await _databaseService.updateWallet(updatedWallet);
      _wallet = updatedWallet;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to add money: $e';
      notifyListeners();
      return false;
    }
  }

  // Deduct money from wallet
  Future<bool> deductMoney(double amount) async {
    if (_wallet == null || _wallet!.balance < amount) {
      _error = 'Insufficient balance';
      notifyListeners();
      return false;
    }

    try {
      final updatedWallet = _wallet!.copyWith(
        balance: _wallet!.balance - amount,
        totalSpentToday: _wallet!.totalSpentToday + amount,
        totalSpentThisMonth: _wallet!.totalSpentThisMonth + amount,
        lastUpdated: DateTime.now(),
      );

      await _databaseService.updateWallet(updatedWallet);
      _wallet = updatedWallet;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to deduct money: $e';
      notifyListeners();
      return false;
    }
  }

  // Check if user can spend amount
  bool canSpend(double amount) {
    if (_wallet == null) return false;
    return _wallet!.canSpend(amount);
  }

  // Get balance
  double get balance => _wallet?.balance ?? 0.0;

  // Formatted balance
  String get formattedBalance => _wallet?.formattedBalance ?? '\$0.00';

  // Add card
  Future<bool> addCard(BankCard card) async {
    try {
      await _databaseService.insertCard(card);
      _cards.add(card);

      // Add to wallet's linked cards
      if (_wallet != null) {
        final linkedCards = List<String>.from(_wallet!.linkedCards);
        linkedCards.add(card.id);

        final updatedWallet = _wallet!.copyWith(
          linkedCards: linkedCards,
          lastUpdated: DateTime.now(),
        );

        await _databaseService.updateWallet(updatedWallet);
        _wallet = updatedWallet;
      }

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to add card: $e';
      notifyListeners();
      return false;
    }
  }

  // Load cards
  Future<void> loadCards(String userId) async {
    try {
      _cards = await _databaseService.getCardsByUserId(userId);
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load cards: $e';
      notifyListeners();
    }
  }

  // Remove card
  Future<bool> removeCard(String cardId) async {
    try {
      await _databaseService.deleteCard(cardId);
      _cards.removeWhere((card) => card.id == cardId);

      // Remove from wallet's linked cards
      if (_wallet != null) {
        final linkedCards = List<String>.from(_wallet!.linkedCards);
        linkedCards.remove(cardId);

        final updatedWallet = _wallet!.copyWith(
          linkedCards: linkedCards,
          lastUpdated: DateTime.now(),
        );

        await _databaseService.updateWallet(updatedWallet);
        _wallet = updatedWallet;
      }

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to remove card: $e';
      notifyListeners();
      return false;
    }
  }

  // Set primary card
  Future<void> setPrimaryCard(String cardId) async {
    try {
      for (var card in _cards) {
        final updatedCard = BankCard(
          id: card.id,
          userId: card.userId,
          cardNumber: card.cardNumber,
          cardHolderName: card.cardHolderName,
          expiryDate: card.expiryDate,
          cardType: card.cardType,
          isPrimary: card.id == cardId,
          nickname: card.nickname,
        );
        await _databaseService.updateCard(updatedCard);
      }

      await loadCards(_wallet!.userId);
    } catch (e) {
      _error = 'Failed to set primary card: $e';
      notifyListeners();
    }
  }

  // Update spending limits
  Future<bool> updateLimits({
    double? dailyLimit,
    double? monthlyLimit,
  }) async {
    if (_wallet == null) return false;

    try {
      final updatedWallet = _wallet!.copyWith(
        dailyLimit: dailyLimit,
        monthlyLimit: monthlyLimit,
        lastUpdated: DateTime.now(),
      );

      await _databaseService.updateWallet(updatedWallet);
      _wallet = updatedWallet;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update limits: $e';
      notifyListeners();
      return false;
    }
  }

  // Reset daily spending (call this daily)
  Future<void> resetDailySpending() async {
    if (_wallet == null) return;

    final updatedWallet = _wallet!.copyWith(
      totalSpentToday: 0.0,
      lastUpdated: DateTime.now(),
    );

    await _databaseService.updateWallet(updatedWallet);
    _wallet = updatedWallet;
    notifyListeners();
  }

  // Reset monthly spending (call this monthly)
  Future<void> resetMonthlySpending() async {
    if (_wallet == null) return;

    final updatedWallet = _wallet!.copyWith(
      totalSpentThisMonth: 0.0,
      lastUpdated: DateTime.now(),
    );

    await _databaseService.updateWallet(updatedWallet);
    _wallet = updatedWallet;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}