import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import 'firebase_service.dart';

class SyncManager {
  static final SyncManager instance = SyncManager._init();
  SyncManager._init();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isSyncing = false;

  void startSyncListener() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      final isOnline = results.any((r) => r != ConnectivityResult.none);
      if (isOnline) {
        debugPrint('[SyncManager] Internet restored. Triggering auto-sync...');
        syncPendingData();
      }
    });
  }

  void stopSyncListener() {
    _connectivitySubscription?.cancel();
  }

  Future<void> syncPendingData() async {
    if (_isSyncing) return;
    _isSyncing = true;

    try {
      final pendingTxns = await DatabaseHelper.instance.getPendingSyncTransactions();
      if (pendingTxns.isEmpty) {
        debugPrint('[SyncManager] No pending transactions to sync.');
        _isSyncing = false;
        return;
      }

      debugPrint('[SyncManager] Found ${pendingTxns.length} pending transactions. Syncing to Firestore...');
      for (var txn in pendingTxns) {
        if (txn.id == null) continue;
        try {
          final firestoreId = await FirebaseService.instance.syncTransactionToCloud(txn);
          await DatabaseHelper.instance.markTransactionSynced(txn.id!, firestoreId);
          debugPrint('[SyncManager] Successfully synced transaction #${txn.invoiceNumber}');
        } catch (e) {
          debugPrint('[SyncManager] Error syncing transaction #${txn.invoiceNumber}: $e');
        }
      }
    } catch (e) {
      debugPrint('[SyncManager] Sync engine error: $e');
    } finally {
      _isSyncing = false;
    }
  }
}
