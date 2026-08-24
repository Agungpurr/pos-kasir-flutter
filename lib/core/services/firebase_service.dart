import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../models/company_model.dart';
import '../../models/store_model.dart';
import '../../models/user_model.dart';
import '../../models/product_model.dart';
import '../../models/transaction_model.dart';

class FirebaseService {
  static final FirebaseService instance = FirebaseService._init();
  FirebaseService._init();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  // --- AUTHENTICATION ---
  Future<UserCredential?> signIn(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      debugPrint('Firebase Auth SignIn Error: $e');
      rethrow;
    }
  }

  Future<UserCredential?> signUp(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      debugPrint('Firebase Auth SignUp Error: $e');
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // --- USERS FIRESTORE ---
  Future<String> syncUserToCloud(UserModel user) async {
    try {
      final userData = user.toMap();
      if (user.firestoreId != null && user.firestoreId!.isNotEmpty) {
        await _db.collection('users').doc(user.firestoreId).set(userData, SetOptions(merge: true));
        return user.firestoreId!;
      } else {
        final docRef = await _db.collection('users').add(userData);
        return docRef.id;
      }
    } catch (e) {
      debugPrint('Error syncing user to Firestore: $e');
      return '';
    }
  }

  // --- COMPANIES FIRESTORE ---
  Future<String> createCompany(CompanyModel company) async {
    try {
      final docRef = await _db.collection('companies').add(company.toMap());
      return docRef.id;
    } catch (e) {
      debugPrint('Error creating company in Firestore: $e');
      return '';
    }
  }

  // --- STORES FIRESTORE ---
  Future<String> createStore(StoreModel store) async {
    try {
      final docRef = await _db.collection('stores').add(store.toMap());
      return docRef.id;
    } catch (e) {
      debugPrint('Error creating store in Firestore: $e');
      return '';
    }
  }

  // --- PRODUCTS FIRESTORE ---
  Future<String> syncProductToCloud(ProductModel product) async {
    try {
      if (product.firestoreId != null && product.firestoreId!.isNotEmpty) {
        await _db.collection('products').doc(product.firestoreId).set(
          product.toMap(),
          SetOptions(merge: true),
        );
        return product.firestoreId!;
      } else {
        final docRef = await _db.collection('products').add(product.toMap());
        return docRef.id;
      }
    } catch (e) {
      debugPrint('Error syncing product to Firestore: $e');
      return '';
    }
  }

  // --- TRANSACTIONS FIRESTORE ---
  Future<String> syncTransactionToCloud(TransactionModel txn) async {
    try {
      final txnData = txn.toMap();
      txnData['items'] = txn.items.map((e) => e.toMap()).toList();
      txnData['sync_status'] = 'synced';

      if (txn.firestoreId != null && txn.firestoreId!.isNotEmpty) {
        await _db.collection('transactions').doc(txn.firestoreId).set(
          txnData,
          SetOptions(merge: true),
        );
        return txn.firestoreId!;
      } else {
        final docRef = await _db.collection('transactions').add(txnData);
        return docRef.id;
      }
    } catch (e) {
      debugPrint('Error syncing transaction to Firestore: $e');
      return '';
    }
  }

  // --- SEED LIVE POPULATE METHOD FOR FIREBASE CONSOLE ---
  Future<void> seedInitialDataToCloud({
    required List<UserModel> users,
    required List<StoreModel> stores,
    required List<ProductModel> products,
  }) async {
    try {
      // Seed default company
      await _db.collection('companies').doc('comp_1').set({
        'name': 'QuickPOS Retail Group',
        'code': 'QUICKPOS-HQ',
        'address': 'Jl. Asia Afrika No. 88, Bandung',
        'phone': '022-88889999',
        'created_at': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));

      // Seed stores
      for (var s in stores) {
        await _db.collection('stores').doc('store_${s.id ?? s.code}').set(s.toMap(), SetOptions(merge: true));
      }

      // Seed users
      for (var u in users) {
        await _db.collection('users').doc('user_${u.username}').set(u.toMap(), SetOptions(merge: true));
      }

      // Seed products
      for (var p in products) {
        await _db.collection('products').doc('prod_${p.id ?? p.name}').set(p.toMap(), SetOptions(merge: true));
      }

      debugPrint('Initial Seed Data pushed to Cloud Firestore successfully!');
    } catch (e) {
      debugPrint('Seed data push error: $e');
    }
  }
}
