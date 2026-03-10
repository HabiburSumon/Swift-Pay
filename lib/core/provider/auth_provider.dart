import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'package:swiftpay_app/feacture/models/user_model.dart';
import 'dart:convert';
import 'package:uuid/uuid.dart';

import '../../feacture/services/database_service.dart';


class AuthProvider extends ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;
  String? _error;
  bool _isAuthenticated = false;

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _isAuthenticated;

  final DatabaseService _databaseService = DatabaseService();

  // Generate account number
  String _generateAccountNumber() {
    final random = DateTime.now().millisecondsSinceEpoch.toString();
    return 'SP${random.substring(random.length - 10)}';
  }

  // Hash password
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  // Register new user
  Future<bool> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    required String pin,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Check if user already exists
      final existingUser = await _databaseService.getUserByEmail(email);
      if (existingUser != null) {
        _error = 'User with this email already exists';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Create new user
      final user = User(
        id: const Uuid().v4(),
        fullName: fullName,
        email: email,
        phoneNumber: phoneNumber,
        createdAt: DateTime.now(),
        accountNumber: _generateAccountNumber(),
        pin: _hashPassword(pin),
        isVerified: false,
      );

      // Save to database
      await _databaseService.insertUser(user);

      // Save credentials
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_email', email);
      await prefs.setString('user_password', _hashPassword(password));

      _currentUser = user;
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Registration failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Login user
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Get user from database
      final user = await _databaseService.getUserByEmail(email);

      if (user == null) {
        _error = 'User not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Verify password
      final prefs = await SharedPreferences.getInstance();
      final savedPassword = prefs.getString('user_password');

      if (savedPassword != _hashPassword(password)) {
        _error = 'Invalid password';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = user;
      _isAuthenticated = true;
      await prefs.setString('user_id', user.id);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Login failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Verify PIN
  Future<bool> verifyPin(String pin) async {
    if (_currentUser == null) return false;

    final hashedPin = _hashPassword(pin);
    return hashedPin == _currentUser!.pin;
  }

  // Update PIN
  Future<bool> updatePin(String oldPin, String newPin) async {
    if (_currentUser == null) return false;

    final isValid = await verifyPin(oldPin);
    if (!isValid) {
      _error = 'Invalid old PIN';
      notifyListeners();
      return false;
    }

    final updatedUser = _currentUser!.copyWith(
      pin: _hashPassword(newPin),
    );

    await _databaseService.updateUser(updatedUser);
    _currentUser = updatedUser;
    notifyListeners();
    return true;
  }

  // Toggle biometric
  Future<void> toggleBiometric(bool enabled) async {
    if (_currentUser == null) return;

    final updatedUser = _currentUser!.copyWith(
      biometricEnabled: enabled,
    );

    await _databaseService.updateUser(updatedUser);
    _currentUser = updatedUser;
    notifyListeners();
  }

  // Update profile
  Future<bool> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? address,
    String? dateOfBirth,
    String? profilePicture,
  }) async {
    if (_currentUser == null) return false;

    try {
      final updatedUser = _currentUser!.copyWith(
        fullName: fullName,
        phoneNumber: phoneNumber,
        address: address,
        dateOfBirth: dateOfBirth,
        profilePicture: profilePicture,
      );

      await _databaseService.updateUser(updatedUser);
      _currentUser = updatedUser;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Update failed: $e';
      notifyListeners();
      return false;
    }
  }

  // Check if logged in
  Future<void> checkAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');

    if (userId != null) {
      final user = await _databaseService.getUserById(userId);
      if (user != null) {
        _currentUser = user;
        _isAuthenticated = true;
        notifyListeners();
      }
    }
  }

  // Logout
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');

    _currentUser = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}