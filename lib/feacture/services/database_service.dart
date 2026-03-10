import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:swiftpay_app/feacture/models/transaction_model.dart';
import 'package:swiftpay_app/feacture/models/user_model.dart';
import 'package:swiftpay_app/feacture/models/wallet_model.dart';

class DatabaseService {
  static Database? _database;
  static final DatabaseService _instance = DatabaseService._internal();

  factory DatabaseService() => _instance;

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'swiftpay.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Users table
    await db.execute('''
      CREATE TABLE users(
        id TEXT PRIMARY KEY,
        fullName TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        phoneNumber TEXT NOT NULL,
        profilePicture TEXT,
        createdAt TEXT NOT NULL,
        isVerified INTEGER DEFAULT 0,
        accountNumber TEXT UNIQUE NOT NULL,
        address TEXT,
        dateOfBirth TEXT,
        biometricEnabled INTEGER DEFAULT 0,
        pin TEXT
      )
    ''');

    // Wallets table
    await db.execute('''
      CREATE TABLE wallets(
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        balance REAL DEFAULT 0.0,
        currency TEXT DEFAULT 'USD',
        isActive INTEGER DEFAULT 1,
        lastUpdated TEXT NOT NULL,
        dailyLimit REAL DEFAULT 5000.0,
        monthlyLimit REAL DEFAULT 50000.0,
        totalSpentToday REAL DEFAULT 0.0,
        totalSpentThisMonth REAL DEFAULT 0.0,
        linkedCards TEXT,
        linkedBankAccounts TEXT,
        FOREIGN KEY (userId) REFERENCES users (id)
      )
    ''');

    // Cards table
    await db.execute('''
      CREATE TABLE cards(
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        cardNumber TEXT NOT NULL,
        cardHolderName TEXT NOT NULL,
        expiryDate TEXT NOT NULL,
        cardType TEXT NOT NULL,
        isPrimary INTEGER DEFAULT 0,
        nickname TEXT,
        FOREIGN KEY (userId) REFERENCES users (id)
      )
    ''');

    // Transactions table
    await db.execute('''
      CREATE TABLE transactions(
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        fee REAL DEFAULT 0.0,
        currency TEXT DEFAULT 'USD',
        status TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        recipientName TEXT,
        recipientAccount TEXT,
        senderName TEXT,
        senderAccount TEXT,
        description TEXT,
        category TEXT,
        referenceNumber TEXT,
        metadata TEXT,
        FOREIGN KEY (userId) REFERENCES users (id)
      )
    ''');

    // Create indexes
    await db.execute('CREATE INDEX idx_user_email ON users(email)');
    await db.execute('CREATE INDEX idx_wallet_userId ON wallets(userId)');
    await db.execute('CREATE INDEX idx_transaction_userId ON transactions(userId)');
    await db.execute('CREATE INDEX idx_transaction_date ON transactions(createdAt)');
  }

  // User CRUD Operations
  Future<void> insertUser(User user) async {
    final db = await database;
    await db.insert('users', user.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<User?> getUserById(String id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isEmpty) return null;
    return User.fromJson(maps.first);
  }

  Future<User?> getUserByEmail(String email) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );

    if (maps.isEmpty) return null;
    return User.fromJson(maps.first);
  }

  Future<void> updateUser(User user) async {
    final db = await database;
    await db.update(
      'users',
      user.toJson(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  Future<void> deleteUser(String id) async {
    final db = await database;
    await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }

  // Wallet CRUD Operations
  Future<void> insertWallet(Wallet wallet) async {
    final db = await database;
    final data = wallet.toJson();
    data['linkedCards'] = wallet.linkedCards.join(',');
    data['linkedBankAccounts'] = wallet.linkedBankAccounts.join(',');
    await db.insert('wallets', data, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Wallet?> getWalletByUserId(String userId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'wallets',
      where: 'userId = ?',
      whereArgs: [userId],
    );

    if (maps.isEmpty) return null;

    final data = Map<String, dynamic>.from(maps.first);
    data['linkedCards'] = (data['linkedCards'] as String?)?.split(',').where((s) => s.isNotEmpty).toList() ?? [];
    data['linkedBankAccounts'] = (data['linkedBankAccounts'] as String?)?.split(',').where((s) => s.isNotEmpty).toList() ?? [];

    return Wallet.fromJson(data);
  }

  Future<void> updateWallet(Wallet wallet) async {
    final db = await database;
    final data = wallet.toJson();
    data['linkedCards'] = wallet.linkedCards.join(',');
    data['linkedBankAccounts'] = wallet.linkedBankAccounts.join(',');
    await db.update(
      'wallets',
      data,
      where: 'id = ?',
      whereArgs: [wallet.id],
    );
  }

  // Card CRUD Operations
  Future<void> insertCard(BankCard card) async {
    final db = await database;
    await db.insert('cards', card.toJson(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<BankCard>> getCardsByUserId(String userId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'cards',
      where: 'userId = ?',
      whereArgs: [userId],
    );

    return List.generate(maps.length, (i) => BankCard.fromJson(maps[i]));
  }

  Future<void> updateCard(BankCard card) async {
    final db = await database;
    await db.update(
      'cards',
      card.toJson(),
      where: 'id = ?',
      whereArgs: [card.id],
    );
  }

  Future<void> deleteCard(String id) async {
    final db = await database;
    await db.delete('cards', where: 'id = ?', whereArgs: [id]);
  }

  // Transaction CRUD Operations
  Future<void> insertTransaction(PaymentTransaction transaction) async {
    final db = await database;
    final data = transaction.toJson();
    if (transaction.metadata != null) {
      data['metadata'] = transaction.metadata.toString();
    }
    await db.insert('transactions', data);
  }

  Future<List<PaymentTransaction>> getTransactionsByUserId(String userId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'transactions',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'createdAt DESC',
    );

    return List.generate(maps.length, (i) => PaymentTransaction.fromJson(maps[i]));
  }

  Future<PaymentTransaction?> getTransactionById(String id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isEmpty) return null;
    return PaymentTransaction.fromJson(maps.first);
  }

  Future<List<PaymentTransaction>> getTransactionsByDateRange(
      String userId,
      DateTime start,
      DateTime end,
      ) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'transactions',
      where: 'userId = ? AND createdAt BETWEEN ? AND ?',
      whereArgs: [userId, start.toIso8601String(), end.toIso8601String()],
      orderBy: 'createdAt DESC',
    );

    return List.generate(maps.length, (i) => PaymentTransaction.fromJson(maps[i]));
  }

  Future<void> updateTransaction(PaymentTransaction transaction) async {
    final db = await database;
    final data = transaction.toJson();
    if (transaction.metadata != null) {
      data['metadata'] = transaction.metadata.toString();
    }
    await db.update(
      'transactions',
      data,
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // Utility methods
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('transactions');
    await db.delete('cards');
    await db.delete('wallets');
    await db.delete('users');
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}