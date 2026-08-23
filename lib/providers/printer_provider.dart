import 'dart:typed_data';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:esc_pos_utils_updated/esc_pos_utils_updated.dart';
import 'package:flutter/material.dart';

import '../core/utils/currency_formatter.dart';
import '../core/utils/date_formatter.dart';
import '../models/store_setting_model.dart';
import '../models/transaction_model.dart';

class PrinterProvider extends ChangeNotifier {
  List<BluetoothInfo> _devices = [];
  BluetoothInfo? _selectedDevice;
  bool _isConnected = false;
  bool _isScanning = false;
  PaperSize _paperSize = PaperSize.mm58;

  List<BluetoothInfo> get devices => _devices;
  BluetoothInfo? get selectedDevice => _selectedDevice;
  bool get isConnected => _isConnected;
  bool get isScanning => _isScanning;
  PaperSize get paperSize => _paperSize;

  void setPaperSize(PaperSize size) {
    _paperSize = size;
    notifyListeners();
  }

  Future<void> scanDevices() async {
    _isScanning = true;
    notifyListeners();

    try {
      _devices = await PrintBluetoothThermal.pairedBluetooths;
      // Keep connection status in sync in case a device was connected previously
      _isConnected = await PrintBluetoothThermal.connectionStatus;
    } catch (e) {
      debugPrint('Error scanning bluetooth devices: $e');
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }

  Future<bool> connect(BluetoothInfo device) async {
    try {
      final connected = await PrintBluetoothThermal.connectionStatus;
      if (!connected) {
        final result = await PrintBluetoothThermal.connect(
          macPrinterAddress: device.macAdress,
        );
        if (result) {
          _selectedDevice = device;
          _isConnected = true;
          notifyListeners();
        }
        return result;
      }
      _selectedDevice = device;
      return true;
    } catch (e) {
      debugPrint('Error connecting printer: $e');
      _isConnected = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      await PrintBluetoothThermal.disconnect;
      _isConnected = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error disconnecting printer: $e');
    }
  }

  Future<bool> printReceipt(
    TransactionModel transaction,
    StoreSettingModel store,
  ) async {
    try {
      final connected = await PrintBluetoothThermal.connectionStatus;
      if (!connected) {
        if (_selectedDevice != null) {
          final res = await connect(_selectedDevice!);
          if (!res) return false;
        } else {
          return false;
        }
      }

      final profile = await CapabilityProfile.load();
      final generator = Generator(_paperSize, profile);
      List<int> bytes = [];

      bytes += generator.text(
        store.storeName,
        styles: const PosStyles(
          align: PosAlign.center,
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
        ),
      );

      if (store.storeAddress.isNotEmpty) {
        bytes += generator.text(
          store.storeAddress,
          styles: const PosStyles(align: PosAlign.center),
        );
      }
      if (store.storePhone.isNotEmpty) {
        bytes += generator.text(
          'Telp: ${store.storePhone}',
          styles: const PosStyles(align: PosAlign.center),
        );
      }

      bytes += generator.feed(1);
      bytes += generator.text(
        '--------------------------------',
        styles: const PosStyles(align: PosAlign.center),
      );

      bytes += generator.text('No. Faktur : ${transaction.invoiceNumber}');
      bytes += generator.text(
        'Tanggal    : ${DateFormatter.formatDateTime(DateTime.parse(transaction.transactionDate))}',
      );
      bytes += generator.text('Kasir      : ${transaction.cashierName}');

      bytes += generator.text(
        '--------------------------------',
        styles: const PosStyles(align: PosAlign.center),
      );

      for (var item in transaction.items) {
        bytes += generator.text(
          item.productName,
          styles: const PosStyles(bold: true),
        );
        final qtyPriceStr =
            '${item.quantity} x ${CurrencyFormatter.format(item.sellPrice)}';
        final subtotalStr = CurrencyFormatter.format(item.subtotal);
        bytes += generator.row([
          PosColumn(text: qtyPriceStr, width: 7),
          PosColumn(
            text: subtotalStr,
            width: 5,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
      }

      bytes += generator.text(
        '--------------------------------',
        styles: const PosStyles(align: PosAlign.center),
      );

      bytes += generator.row([
        PosColumn(text: 'Subtotal', width: 6),
        PosColumn(
          text: CurrencyFormatter.format(transaction.totalAmount),
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);

      if (transaction.discountAmount > 0) {
        bytes += generator.row([
          PosColumn(text: 'Diskon', width: 6),
          PosColumn(
            text: '-${CurrencyFormatter.format(transaction.discountAmount)}',
            width: 6,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
      }

      if (transaction.taxAmount > 0) {
        bytes += generator.row([
          PosColumn(text: 'PPN', width: 6),
          PosColumn(
            text: CurrencyFormatter.format(transaction.taxAmount),
            width: 6,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
      }

      bytes += generator.row([
        PosColumn(text: 'TOTAL', width: 6, styles: const PosStyles(bold: true)),
        PosColumn(
          text: CurrencyFormatter.format(transaction.grandTotal),
          width: 6,
          styles: const PosStyles(align: PosAlign.right, bold: true),
        ),
      ]);

      bytes += generator.row([
        PosColumn(
          text: 'Bayar (${transaction.paymentMethod.toUpperCase()})',
          width: 7,
        ),
        PosColumn(
          text: CurrencyFormatter.format(transaction.payAmount),
          width: 5,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);

      bytes += generator.row([
        PosColumn(text: 'Kembalian', width: 6),
        PosColumn(
          text: CurrencyFormatter.format(transaction.changeAmount),
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);

      bytes += generator.feed(1);
      bytes += generator.text(
        '--------------------------------',
        styles: const PosStyles(align: PosAlign.center),
      );

      if (store.receiptFooter.isNotEmpty) {
        bytes += generator.text(
          store.receiptFooter,
          styles: const PosStyles(align: PosAlign.center),
        );
      }

      bytes += generator.feed(2);
      bytes += generator.cut();

      final result = await PrintBluetoothThermal.writeBytes(
        Uint8List.fromList(bytes),
      );
      return result;
    } catch (e) {
      debugPrint('Error printing receipt: $e');
      return false;
    }
  }
}
