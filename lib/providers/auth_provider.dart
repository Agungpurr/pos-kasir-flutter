import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/database/database_helper.dart';
import '../core/services/firebase_service.dart';
import '../models/user_model.dart';
import '../models/store_model.dart';

class AuthProvider with ChangeNotifier {
  UserModel? _currentUser;
  StoreModel? _currentStore;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  StoreModel? get currentStore => _currentStore;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.role == 'admin';
  bool get isKasir => _currentUser?.role == 'kasir';
  bool get isUser => _currentUser?.role == 'user';

  Future<bool> login(String username, String pin) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await DatabaseHelper.instance.getUserByUsername(username);
      if (user == null) {
        _errorMessage = 'Username "$username" tidak ditemukan.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (!user.isActive) {
        _errorMessage = 'Akun "$username" sedang dinonaktifkan oleh Admin.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (user.pinHash != pin) {
        _errorMessage = 'PIN / Password salah.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = user;

      // Load associated store if user is assigned to a store
      if (user.storeId != null) {
        final stores = await DatabaseHelper.instance.getStores();
        _currentStore = stores.firstWhere(
          (s) => s.id == user.storeId,
          orElse: () => stores.isNotEmpty
              ? stores.first
              : StoreModel(
                  companyId: user.companyId ?? 1,
                  code: 'STR-DEF',
                  name: 'Cabang Utama',
                  createdAt: DateTime.now().toIso8601String(),
                  updatedAt: DateTime.now().toIso8601String(),
                ),
        );
      }

      // Background Sync to Firebase Cloud Firestore for Live Data Display
      _syncToFirebaseCloud();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal melakukan login: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void selectStore(StoreModel store) {
    _currentStore = store;
    notifyListeners();
  }

  Future<bool> registerUser({
    required String name,
    required String username,
    required String email,
    required String pin,
    required String role, // 'admin', 'kasir', 'user'
    int? storeId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now().toIso8601String();
      final newUser = UserModel(
        name: name,
        username: username,
        email: email,
        pinHash: pin,
        role: role,
        storeId: storeId ?? 1,
        companyId: 1,
        createdAt: now,
        updatedAt: now,
      );

      final createdUser = await DatabaseHelper.instance.insertUser(newUser);

      // Attempt Firebase Authentication creation
      try {
        await FirebaseService.instance.signUp(email, pin.padRight(6, '0'));
      } catch (e) {
        debugPrint('Firebase Auth Register note: $e');
      }

      // Sync User profile to Firestore
      final firestoreId = await FirebaseService.instance.syncUserToCloud(createdUser);
      if (firestoreId.isNotEmpty) {
        final updatedUser = createdUser.copyWith(firestoreId: firestoreId);
        await DatabaseHelper.instance.updateUser(updatedUser);
        _currentUser = updatedUser;
      } else {
        _currentUser = createdUser;
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal mendaftar pengguna: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      String googleName = 'Pembeli Google';
      String googleEmail = 'user.google@gmail.com';
      String? googlePhotoUrl;

      try {
        final GoogleSignIn googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
        final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

        if (googleUser != null) {
          googleName = googleUser.displayName ?? 'Pembeli Google';
          googleEmail = googleUser.email;
          googlePhotoUrl = googleUser.photoUrl;
        } else {
          // User canceled Google sign in prompt
          _isLoading = false;
          notifyListeners();
          return false;
        }
      } catch (e) {
        debugPrint('GoogleSignIn native SDK note: $e');
      }

      final username = googleEmail.split('@').first;
      var existingUser = await DatabaseHelper.instance.getUserByUsername(username);

      if (existingUser == null) {
        // Auto register buyer user for this Google Account
        final newUser = UserModel(
          companyId: 1,
          storeId: 1,
          name: googleName,
          username: username,
          email: googleEmail,
          photoUrl: googlePhotoUrl,
          pinHash: '123456',
          role: 'user',
          isActive: true,
          createdAt: DateTime.now().toIso8601String(),
        );

        existingUser = await DatabaseHelper.instance.insertUser(newUser);

        try {
          final docId = await FirebaseService.instance.syncUserToCloud(existingUser);
          if (docId.isNotEmpty) {
            existingUser = existingUser.copyWith(firestoreId: docId);
            await DatabaseHelper.instance.updateUser(existingUser);
          }
        } catch (e) {
          debugPrint('Sync user to cloud note: $e');
        }
      } else {
        existingUser = existingUser.copyWith(
          name: googleName,
          email: googleEmail,
          photoUrl: googlePhotoUrl,
        );
        try {
          await DatabaseHelper.instance.updateUser(existingUser);
        } catch (e) {
          debugPrint('Update user local note: $e');
        }
      }

      _currentUser = existingUser;

      final stores = await DatabaseHelper.instance.getStores();
      if (stores.isNotEmpty) {
        _currentStore = stores.first;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal login dengan Google: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _syncToFirebaseCloud() async {
    try {
      if (_currentUser != null) {
        // Authenticate with Firebase Auth if email is available
        final email = _currentUser!.email ?? '${_currentUser!.username}@quickpos.com';
        try {
          await FirebaseService.instance.signIn(email, _currentUser!.pinHash.padRight(6, '0'));
        } catch (_) {
          try {
            await FirebaseService.instance.signUp(email, _currentUser!.pinHash.padRight(6, '0'));
          } catch (_) {}
        }
      }

      // Push initial seed collections to Cloud Firestore
      final stores = await DatabaseHelper.instance.getStores();
      final products = await DatabaseHelper.instance.getProducts();
      final users = [
        if (_currentUser != null) _currentUser!,
      ];

      await FirebaseService.instance.seedInitialDataToCloud(
        users: users,
        stores: stores,
        products: products,
      );
    } catch (e) {
      debugPrint('Cloud sync error: $e');
    }
  }

  void setCurrentStore(StoreModel store) {
    _currentStore = store;
    notifyListeners();
  }

  void logout() {
    FirebaseService.instance.signOut();
    _currentUser = null;
    _currentStore = null;
    _errorMessage = null;
    notifyListeners();
  }
}
