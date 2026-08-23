import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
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
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    const textType = 'TEXT NOT NULL';
    const integerType = 'INTEGER NOT NULL';
    const realType = 'REAL NOT NULL';

    // 1. Tabel Categories
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name $textType,
        icon_name TEXT DEFAULT 'category',
        created_at $textType
      )
    ''');

    // 2. Tabel Products
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER,
        barcode TEXT UNIQUE,
        name $textType,
        buy_price $realType DEFAULT 0.0,
        sell_price $realType DEFAULT 0.0,
        stock $integerType DEFAULT 0,
        min_stock $integerType DEFAULT 5,
        unit TEXT DEFAULT 'pcs',
        created_at $textType,
        updated_at $textType,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    // 3. Tabel Transactions
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT UNIQUE NOT NULL,
        transaction_date $textType,
        total_amount $realType,
        discount_amount REAL DEFAULT 0.0,
        tax_amount REAL DEFAULT 0.0,
        grand_total $realType,
        pay_amount $realType,
        change_amount $realType,
        payment_method $textType,
        status TEXT NOT NULL DEFAULT 'completed',
        cashier_name TEXT DEFAULT 'Kasir Utama',
        notes TEXT,
        created_at $textType
      )
    ''');

    // 4. Tabel Transaction Items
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

    // 5. Tabel Store Settings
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

    // Inisialisasi Data Awal (Seed Data)
    await _seedInitialData(db);
  }

  Future<void> _seedInitialData(Database db) async {
    final now = DateTime.now().toIso8601String();

    // Store Settings Initial
    await db.insert('store_settings', {
      'id': 1,
      'store_name': 'QuickPOS Pet & Retail',
      'store_address': 'Jl. Raya Utama No. 88, Jakarta',
      'store_phone': '0812-3456-7890',
      'receipt_footer': 'Terima kasih telah berbelanja!\nSemoga hari Anda menyenangkan.',
      'admin_pin': '123456',
      'created_at': now,
    });

    // Initial Categories
    final cat1 = await db.insert('categories', {'name': 'Makanan & Nutrisi', 'icon_name': 'fastfood', 'created_at': now});
    final cat2 = await db.insert('categories', {'name': 'Minuman & Susu', 'icon_name': 'local_drink', 'created_at': now});
    final cat3 = await db.insert('categories', {'name': 'Aksesoris & Perlengkapan', 'icon_name': 'pets', 'created_at': now});
    final cat4 = await db.insert('categories', {'name': 'Lain-lain', 'icon_name': 'category', 'created_at': now});

    // Initial Sample Products
    await db.insert('products', {
      'category_id': cat1,
      'barcode': '899123456001',
      'name': 'Makanan Kucing Premium 1kg',
      'buy_price': 35000.0,
      'sell_price': 48000.0,
      'stock': 25,
      'min_stock': 5,
      'unit': 'pack',
      'created_at': now,
      'updated_at': now,
    });

    await db.insert('products', {
      'category_id': cat2,
      'barcode': '899123456002',
      'name': 'Susu Segar Pet Milk 250ml',
      'buy_price': 12000.0,
      'sell_price': 18000.0,
      'stock': 40,
      'min_stock': 10,
      'unit': 'botol',
      'created_at': now,
      'updated_at': now,
    });

    await db.insert('products', {
      'category_id': cat3,
      'barcode': '899123456003',
      'name': 'Tempat Makan Anti Tumpah',
      'buy_price': 20000.0,
      'sell_price': 32000.0,
      'stock': 15,
      'min_stock': 3,
      'unit': 'pcs',
      'created_at': now,
      'updated_at': now,
    });

    await db.insert('products', {
      'category_id': cat4,
      'barcode': '899123456004',
      'name': 'Shampoo Perawatan 100ml',
      'buy_price': 25000.0,
      'sell_price': 40000.0,
      'stock': 8,
      'min_stock': 3,
      'unit': 'botol',
      'created_at': now,
      'updated_at': now,
    });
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
  Future<List<ProductModel>> getProducts({String? query, int? categoryId}) async {
    final db = await instance.database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (query != null && query.trim().isNotEmpty) {
      whereClause += '(p.name LIKE ? OR p.barcode LIKE ?)';
      whereArgs.add('%${query.trim()}%');
      whereArgs.add('%${query.trim()}%');
    }

    if (categoryId != null && categoryId > 0) {
      if (whereClause.isNotEmpty) whereClause += ' AND ';
      whereClause += 'p.category_id = ?';
      whereArgs.add(categoryId);
    }

    final sql = '''
      SELECT p.*, c.name as category_name 
      FROM products p
      LEFT JOIN categories c ON p.category_id = c.id
      ${whereClause.isNotEmpty ? 'WHERE $whereClause' : ''}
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
      // 1. Insert Header Transaksi
      final txnId = await txn.insert('transactions', transaction.toMap());

      // 2. Insert Items & Potong Stok Produk
      List<TransactionItemModel> insertedItems = [];
      for (var item in transaction.items) {
        final itemMap = item.toMap();
        itemMap['transaction_id'] = txnId;
        final itemId = await txn.insert('transaction_items', itemMap);
        insertedItems.add(TransactionItemModel(
          id: itemId,
          transactionId: txnId,
          productId: item.productId,
          productName: item.productName,
          buyPrice: item.buyPrice,
          sellPrice: item.sellPrice,
          quantity: item.quantity,
          subtotal: item.subtotal,
        ));

        // Deduct Stock Atomically
        await txn.rawUpdate('''
          UPDATE products 
          SET stock = stock - ?, updated_at = ? 
          WHERE id = ?
        ''', [item.quantity, DateTime.now().toIso8601String(), item.productId]);
      }

      return transaction.copyWith(id: txnId, items: insertedItems);
    });
  }

  Future<List<TransactionModel>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    String? query,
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

  Future<bool> voidTransaction(int transactionId) async {
    final db = await instance.database;

    return await db.transaction((txn) async {
      // 1. Get Transaction Items
      final itemsResult = await txn.query(
        'transaction_items',
        where: 'transaction_id = ?',
        whereArgs: [transactionId],
      );

      // 2. Restore Products Stock
      for (var row in itemsResult) {
        final productId = row['product_id'] as int;
        final qty = row['quantity'] as int;
        await txn.rawUpdate('''
          UPDATE products 
          SET stock = stock + ?, updated_at = ? 
          WHERE id = ?
        ''', [qty, DateTime.now().toIso8601String(), productId]);
      }

      // 3. Update Transaction Status to 'void'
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
      storeName: 'QuickPOS Pet & Retail',
      storeAddress: 'Jl. Raya Utama No. 88, Jakarta',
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
      await database; // Re-open DB
      return true;
    }
    return false;
  }
}
