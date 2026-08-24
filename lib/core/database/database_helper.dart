import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../models/company_model.dart';
import '../../models/store_model.dart';
import '../../models/user_model.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../../models/transaction_model.dart';
import '../../models/transaction_item_model.dart';
import '../../models/store_setting_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('pos_kasir.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 4,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onOpen: (db) async {
        try { await db.execute('ALTER TABLE users ADD COLUMN photo_url TEXT'); } catch (_) {}
      },
      onCreate: _createDB,
      onUpgrade: _onUpgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    const textType = 'TEXT NOT NULL';
    const integerType = 'INTEGER NOT NULL';
    const realType = 'REAL NOT NULL';

    // 1. Tabel Companies (Induk Usaha)
    await db.execute('''
      CREATE TABLE companies (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        firestore_id TEXT UNIQUE,
        code TEXT UNIQUE NOT NULL,
        name $textType,
        owner_name TEXT,
        created_at $textType
      )
    ''');

    // 2. Tabel Stores (Toko Cabang)
    await db.execute('''
      CREATE TABLE stores (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        firestore_id TEXT UNIQUE,
        company_id $integerType,
        code TEXT UNIQUE NOT NULL,
        name $textType,
        address TEXT,
        phone TEXT,
        max_cashiers INTEGER NOT NULL DEFAULT 3,
        created_at $textType,
        updated_at $textType,
        FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE CASCADE
      )
    ''');

    // 3. Tabel Users (Hak Akses & Slot Kasir)
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        firestore_id TEXT UNIQUE,
        company_id INTEGER,
        store_id INTEGER,
        name $textType,
        username TEXT UNIQUE NOT NULL,
        email TEXT,
        photo_url TEXT,
        pin_hash $textType,
        role $textType,
        cashier_number INTEGER,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at $textType,
        FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE SET NULL,
        FOREIGN KEY (store_id) REFERENCES stores (id) ON DELETE SET NULL
      )
    ''');

    // 4. Tabel Categories
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        firestore_id TEXT UNIQUE,
        company_id INTEGER,
        name $textType,
        icon_name TEXT DEFAULT 'category',
        created_at $textType,
        FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE SET NULL
      )
    ''');

    // 5. Tabel Products
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        firestore_id TEXT UNIQUE,
        company_id INTEGER,
        store_id INTEGER,
        category_id INTEGER,
        barcode TEXT UNIQUE,
        name $textType,
        buy_price $realType DEFAULT 0.0,
        sell_price $realType DEFAULT 0.0,
        stock $integerType DEFAULT 0,
        min_stock $integerType DEFAULT 5,
        unit TEXT DEFAULT 'pcs',
        image_url TEXT,
        local_image_path TEXT,
        created_at $textType,
        updated_at $textType,
        FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE CASCADE,
        FOREIGN KEY (store_id) REFERENCES stores (id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    // 6. Tabel Transactions
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        firestore_id TEXT UNIQUE,
        company_id INTEGER,
        store_id INTEGER,
        cashier_user_id INTEGER,
        invoice_number TEXT UNIQUE NOT NULL,
        transaction_date $textType,
        total_amount $realType,
        discount_amount REAL DEFAULT 0.0,
        tax_amount REAL DEFAULT 0.0,
        grand_total $realType,
        pay_amount $realType,
        change_amount $realType,
        payment_method $textType,
        payment_channel TEXT,
        payment_gateway_ref TEXT,
        status TEXT NOT NULL DEFAULT 'completed',
        sync_status TEXT NOT NULL DEFAULT 'synced',
        cashier_name TEXT DEFAULT 'Kasir Utama',
        cashier_number INTEGER,
        notes TEXT,
        created_at $textType,
        FOREIGN KEY (company_id) REFERENCES companies (id),
        FOREIGN KEY (store_id) REFERENCES stores (id),
        FOREIGN KEY (cashier_user_id) REFERENCES users (id)
      )
    ''');

    // 7. Tabel Transaction Items
    await db.execute('''
      CREATE TABLE transaction_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id $integerType,
        product_id $integerType,
        product_name $textType,
        buy_price $realType,
        sell_price $realType,
        quantity $integerType,
        subtotal $realType,
        FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE RESTRICT
      )
    ''');

    // 8. Tabel Store Settings
    await db.execute('''
      CREATE TABLE store_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        store_name $textType DEFAULT 'Toko Kasir Pintar',
        store_address TEXT DEFAULT '',
        store_phone TEXT DEFAULT '',
        receipt_footer TEXT DEFAULT 'Terima kasih atas kunjungan Anda!',
        admin_pin TEXT DEFAULT '123456',
        created_at $textType
      )
    ''');

    await _seedInitialData(db);
  }

  Future<void> _onUpgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS companies (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          firestore_id TEXT UNIQUE,
          code TEXT UNIQUE NOT NULL,
          name TEXT NOT NULL,
          owner_name TEXT,
          created_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS stores (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          firestore_id TEXT UNIQUE,
          company_id INTEGER NOT NULL,
          code TEXT UNIQUE NOT NULL,
          name TEXT NOT NULL,
          address TEXT,
          phone TEXT,
          max_cashiers INTEGER NOT NULL DEFAULT 3,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE CASCADE
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          firestore_id TEXT UNIQUE,
          company_id INTEGER,
          store_id INTEGER,
          name TEXT NOT NULL,
          username TEXT UNIQUE NOT NULL,
          pin_hash TEXT NOT NULL,
          role TEXT NOT NULL,
          cashier_number INTEGER,
          is_active INTEGER NOT NULL DEFAULT 1,
          created_at TEXT NOT NULL,
          FOREIGN KEY (company_id) REFERENCES companies (id) ON DELETE SET NULL,
          FOREIGN KEY (store_id) REFERENCES stores (id) ON DELETE SET NULL
        )
      ''');

      // Alter table add columns safely
      try { await db.execute('ALTER TABLE categories ADD COLUMN firestore_id TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE categories ADD COLUMN company_id INTEGER'); } catch (_) {}

      try { await db.execute('ALTER TABLE products ADD COLUMN firestore_id TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE products ADD COLUMN company_id INTEGER'); } catch (_) {}
      try { await db.execute('ALTER TABLE products ADD COLUMN store_id INTEGER'); } catch (_) {}
      try { await db.execute('ALTER TABLE products ADD COLUMN image_url TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE products ADD COLUMN local_image_path TEXT'); } catch (_) {}

      try { await db.execute('ALTER TABLE transactions ADD COLUMN firestore_id TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE transactions ADD COLUMN company_id INTEGER'); } catch (_) {}
      try { await db.execute('ALTER TABLE transactions ADD COLUMN store_id INTEGER'); } catch (_) {}
      try { await db.execute('ALTER TABLE transactions ADD COLUMN cashier_user_id INTEGER'); } catch (_) {}
      try { await db.execute('ALTER TABLE transactions ADD COLUMN payment_channel TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE transactions ADD COLUMN payment_gateway_ref TEXT'); } catch (_) {}
      try { await db.execute('ALTER TABLE transactions ADD COLUMN sync_status TEXT NOT NULL DEFAULT "synced"'); } catch (_) {}
      try { await db.execute('ALTER TABLE transactions ADD COLUMN cashier_number INTEGER'); } catch (_) {}
    }

    if (oldVersion < 4) {
      try { await db.execute('ALTER TABLE users ADD COLUMN photo_url TEXT'); } catch (_) {}
    }
  }

  Future<void> _seedInitialData(Database db) async {
    final now = DateTime.now().toIso8601String();

    // Default Seed Company & Store
    final companyId = await db.insert('companies', {
      'code': 'CMP-MAIN',
      'name': 'QuickPOS Retail Indonesia',
      'owner_name': 'Owner Utama',
      'created_at': now,
    });

    final storeId = await db.insert('stores', {
      'company_id': companyId,
      'code': 'STR-DAGO',
      'name': 'QuickPOS Cabang Utama',
      'address': 'Jl. Raya Utama No. 88',
      'phone': '0812-3456-7890',
      'max_cashiers': 3,
      'created_at': now,
      'updated_at': now,
    });

    // Default Admin & Cashier User
    await db.insert('users', {
      'company_id': companyId,
      'store_id': storeId,
      'name': 'Admin Master',
      'username': 'admin',
      'pin_hash': '123456',
      'role': 'admin',
      'is_active': 1,
      'created_at': now,
    });

    await db.insert('users', {
      'company_id': companyId,
      'store_id': storeId,
      'name': 'Kasir Terminal 1',
      'username': 'kasir1',
      'pin_hash': '123456',
      'role': 'kasir',
      'cashier_number': 1,
      'is_active': 1,
      'created_at': now,
    });

    // Store Settings Initial
    await db.insert('store_settings', {
      'id': 1,
      'store_name': 'QuickPOS Cabang Utama',
      'store_address': 'Jl. Raya Utama No. 88',
      'store_phone': '0812-3456-7890',
      'receipt_footer': 'Terima kasih telah berbelanja!\nSemoga hari Anda menyenangkan.',
      'admin_pin': '123456',
      'created_at': now,
    });

    // Initial Categories
    final cat1 = await db.insert('categories', {'company_id': companyId, 'name': 'Makanan & Nutrisi', 'icon_name': 'fastfood', 'created_at': now});
    final cat2 = await db.insert('categories', {'company_id': companyId, 'name': 'Minuman & Susu', 'icon_name': 'local_drink', 'created_at': now});
    final cat3 = await db.insert('categories', {'company_id': companyId, 'name': 'Aksesoris & Perlengkapan', 'icon_name': 'pets', 'created_at': now});
    final cat4 = await db.insert('categories', {'company_id': companyId, 'name': 'Lain-lain', 'icon_name': 'category', 'created_at': now});

  }

  Future<void> deleteAllProducts() async {
    final db = await instance.database;
    await db.delete('products');
  }

  // --- COMPANIES DAOs ---
  Future<List<CompanyModel>> getCompanies() async {
    final db = await instance.database;
    final result = await db.query('companies', orderBy: 'name ASC');
    return result.map((json) => CompanyModel.fromMap(json)).toList();
  }

  Future<CompanyModel> insertCompany(CompanyModel company) async {
    final db = await instance.database;
    final id = await db.insert('companies', company.toMap());
    return company.copyWith(id: id);
  }

  // --- STORES DAOs ---
  Future<List<StoreModel>> getStores({int? companyId}) async {
    final db = await instance.database;
    final where = companyId != null ? 'company_id = ?' : null;
    final whereArgs = companyId != null ? [companyId] : null;
    final result = await db.query('stores', where: where, whereArgs: whereArgs, orderBy: 'name ASC');
    return result.map((json) => StoreModel.fromMap(json)).toList();
  }

  Future<StoreModel> insertStore(StoreModel store) async {
    final db = await instance.database;
    final id = await db.insert('stores', store.toMap());
    return store.copyWith(id: id);
  }

  // --- USERS DAOs ---
  Future<List<UserModel>> getUsers({int? storeId}) async {
    final db = await instance.database;
    final where = storeId != null ? 'store_id = ?' : null;
    final whereArgs = storeId != null ? [storeId] : null;
    final result = await db.query('users', where: where, whereArgs: whereArgs, orderBy: 'name ASC');
    return result.map((json) => UserModel.fromMap(json)).toList();
  }

  Future<UserModel?> getUserByUsername(String username) async {
    final db = await instance.database;
    final result = await db.query('users', where: 'username = ?', whereArgs: [username], limit: 1);
    if (result.isNotEmpty) {
      return UserModel.fromMap(result.first);
    }
    return null;
  }

  Future<UserModel> insertUser(UserModel user) async {
    final db = await instance.database;
    // Check max cashiers limit if role == 'kasir'
    if (user.role == 'kasir' && user.storeId != null) {
      final storeRes = await db.query('stores', where: 'id = ?', whereArgs: [user.storeId], limit: 1);
      if (storeRes.isNotEmpty) {
        final store = StoreModel.fromMap(storeRes.first);
        final currentCashiers = await db.rawQuery(
          'SELECT COUNT(*) as cnt FROM users WHERE store_id = ? AND role = "kasir"',
          [user.storeId],
        );
        final count = Sqflite.firstIntValue(currentCashiers) ?? 0;
        if (count >= store.maxCashiers) {
          throw Exception('Toko "${store.name}" telah mencapai limit maksimum kasir (${store.maxCashiers} Kasir).');
        }
      }
    }
    final id = await db.insert('users', user.toMap());
    return user.copyWith(id: id);
  }

  Future<int> updateUser(UserModel user) async {
    final db = await instance.database;
    return await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  // --- CATEGORIES DAOs ---
  Future<List<CategoryModel>> getCategories() async {
    final db = await instance.database;
    final result = await db.query('categories', orderBy: 'name ASC');
    return result.map((json) => CategoryModel.fromMap(json)).toList();
  }

  Future<CategoryModel> insertCategory(CategoryModel category) async {
    final db = await instance.database;
    final id = await db.insert('categories', category.toMap());
    return category.copyWith(id: id);
  }

  Future<int> updateCategory(CategoryModel category) async {
    final db = await instance.database;
    return await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<int> deleteCategory(int id) async {
    final db = await instance.database;
    return await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // --- PRODUCTS DAOs ---
  Future<List<ProductModel>> getProducts({String? query, int? categoryId, int? storeId}) async {
    final db = await instance.database;
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (query != null && query.trim().isNotEmpty) {
      whereClauses.add('(p.name LIKE ? OR p.barcode LIKE ?)');
      whereArgs.add('%${query.trim()}%');
      whereArgs.add('%${query.trim()}%');
    }

    if (categoryId != null && categoryId > 0) {
      whereClauses.add('p.category_id = ?');
      whereArgs.add(categoryId);
    }

    if (storeId != null && storeId > 0) {
      whereClauses.add('(p.store_id IS NULL OR p.store_id = ?)');
      whereArgs.add(storeId);
    }

    final whereSql = whereClauses.isNotEmpty ? 'WHERE ${whereClauses.join(' AND ')}' : '';
    final sql = '''
      SELECT p.*, c.name as category_name 
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      $whereSql
      ORDER BY p.name ASC
    ''';

    final result = await db.rawQuery(sql, whereArgs);
    return result.map((json) => ProductModel.fromMap(json)).toList();
  }

  Future<ProductModel?> getProductByBarcode(String barcode) async {
    final db = await instance.database;
    final sql = '''
      SELECT p.*, c.name as category_name 
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      WHERE p.barcode = ?
      LIMIT 1
    ''';
    final result = await db.rawQuery(sql, [barcode]);
    if (result.isNotEmpty) {
      return ProductModel.fromMap(result.first);
    }
    return null;
  }

  Future<ProductModel> insertProduct(ProductModel product) async {
    final db = await instance.database;
    final id = await db.insert('products', product.toMap());
    return product.copyWith(id: id);
  }

  Future<int> updateProduct(ProductModel product) async {
    final db = await instance.database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await instance.database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  // --- TRANSACTIONS & ATOMIC SAVING DAOs ---
  Future<TransactionModel> createTransaction(TransactionModel transaction) async {
    final db = await instance.database;

    return await db.transaction((txn) async {
      final txnId = await txn.insert('transactions', transaction.toMap());
      List<TransactionItemModel> insertedItems = [];

      for (var item in transaction.items) {
        final itemMap = item.toMap();
        itemMap['transaction_id'] = txnId;
        
        int? validProductId;
        if (item.productId != null && item.productId! > 0) {
          final pCheck = await txn.query('products', where: 'id = ?', whereArgs: [item.productId]);
          if (pCheck.isNotEmpty) {
            validProductId = item.productId;
          }
        }
        itemMap['product_id'] = validProductId;

        final itemId = await txn.insert('transaction_items', itemMap);
        insertedItems.add(TransactionItemModel(
          id: itemId,
          transactionId: txnId,
          productId: validProductId,
          productName: item.productName,
          buyPrice: item.buyPrice,
          sellPrice: item.sellPrice,
          quantity: item.quantity,
          subtotal: item.subtotal,
        ));

        // Deduct Stock Atomically if validProductId exists
        if (validProductId != null) {
          await txn.rawUpdate('''
            UPDATE products 
            SET stock = stock - ?, updated_at = ? 
            WHERE id = ?
          ''', [item.quantity, DateTime.now().toIso8601String(), validProductId]);
        }
      }

      return transaction.copyWith(id: txnId, items: insertedItems);
    });
  }

  Future<List<TransactionModel>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    String? query,
    int? storeId,
  }) async {
    final db = await instance.database;
    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (startDate != null) {
      whereClauses.add('transaction_date >= ?');
      whereArgs.add(startDate.toIso8601String());
    }

    if (endDate != null) {
      whereClauses.add('transaction_date <= ?');
      whereArgs.add(endDate.toIso8601String());
    }

    if (status != null && status.isNotEmpty) {
      whereClauses.add('status = ?');
      whereArgs.add(status);
    }

    if (storeId != null && storeId > 0) {
      whereClauses.add('(store_id IS NULL OR store_id = 0 OR store_id = ?)');
      whereArgs.add(storeId);
    }

    if (query != null && query.trim().isNotEmpty) {
      whereClauses.add('(invoice_number LIKE ? OR cashier_name LIKE ?)');
      whereArgs.add('%${query.trim()}%');
      whereArgs.add('%${query.trim()}%');
    }

    final whereSql = whereClauses.isNotEmpty ? 'WHERE ${whereClauses.join(' AND ')}' : '';
    final sql = 'SELECT * FROM transactions $whereSql ORDER BY id DESC';

    final result = await db.rawQuery(sql, whereArgs);
    List<TransactionModel> transactions = [];

    for (var row in result) {
      final txnId = row['id'] as int;
      final itemsResult = await db.query(
        'transaction_items',
        where: 'transaction_id = ?',
        whereArgs: [txnId],
      );
      final items = itemsResult.map((json) => TransactionItemModel.fromMap(json)).toList();
      transactions.add(TransactionModel.fromMap(row, items: items));
    }

    return transactions;
  }

  Future<List<TransactionModel>> getPendingSyncTransactions() async {
    final db = await instance.database;
    final result = await db.query('transactions', where: 'sync_status = ?', whereArgs: ['pending_sync']);
    List<TransactionModel> transactions = [];
    for (var row in result) {
      final txnId = row['id'] as int;
      final itemsResult = await db.query('transaction_items', where: 'transaction_id = ?', whereArgs: [txnId]);
      final items = itemsResult.map((json) => TransactionItemModel.fromMap(json)).toList();
      transactions.add(TransactionModel.fromMap(row, items: items));
    }
    return transactions;
  }

  Future<void> markTransactionSynced(int localTxnId, String firestoreId) async {
    final db = await instance.database;
    await db.update(
      'transactions',
      {'sync_status': 'synced', 'firestore_id': firestoreId},
      where: 'id = ?',
      whereArgs: [localTxnId],
    );
  }

  Future<bool> voidTransaction(int transactionId) async {
    final db = await instance.database;

    return await db.transaction((txn) async {
      final itemsResult = await txn.query(
        'transaction_items',
        where: 'transaction_id = ?',
        whereArgs: [transactionId],
      );

      for (var row in itemsResult) {
        final productId = row['product_id'] as int;
        final qty = row['quantity'] as int;
        await txn.rawUpdate('''
          UPDATE products 
          SET stock = stock + ?, updated_at = ? 
          WHERE id = ?
        ''', [qty, DateTime.now().toIso8601String(), productId]);
      }

      final rows = await txn.update(
        'transactions',
        {'status': 'void'},
        where: 'id = ?',
        whereArgs: [transactionId],
      );

      return rows > 0;
    });
  }

  // --- STORE SETTINGS DAOs ---
  Future<StoreSettingModel> getStoreSetting() async {
    final db = await instance.database;
    final result = await db.query('store_settings', where: 'id = 1');
    if (result.isNotEmpty) {
      return StoreSettingModel.fromMap(result.first);
    }
    final defaultSettings = StoreSettingModel(
      storeName: 'QuickPOS Cabang Utama',
      storeAddress: 'Jl. Raya Utama No. 88',
      storePhone: '0812-3456-7890',
      receiptFooter: 'Terima kasih telah berbelanja!',
      createdAt: DateTime.now().toIso8601String(),
    );
    await db.insert('store_settings', defaultSettings.toMap());
    return defaultSettings;
  }

  Future<int> updateStoreSetting(StoreSettingModel setting) async {
    final db = await instance.database;
    return await db.update(
      'store_settings',
      setting.toMap(),
      where: 'id = 1',
    );
  }

  // --- BACKUP & RESTORE ---
  Future<String> exportDatabasePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'pos_kasir.db');
  }

  Future<bool> restoreDatabase(String sourceFilePath) async {
    final dbPath = await getDatabasesPath();
    final targetPath = join(dbPath, 'pos_kasir.db');

    if (_database != null) {
      await _database!.close();
      _database = null;
    }

    final sourceFile = File(sourceFilePath);
    if (await sourceFile.exists()) {
      await sourceFile.copy(targetPath);
      await database;
      return true;
    }
    return false;
  }
}
