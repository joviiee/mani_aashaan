// lib/data/isar_service.dart
import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../models/expense.dart';
import '../models/category.dart';

class IsarService {
  static Isar? _isar;
  static Future<Isar>? _opening;

  static Future<Isar> open() {
    if (Isar.instanceNames.isNotEmpty) {
      // BUG-17 fix: always sync _isar when reusing an existing instance
      _isar = Isar.getInstance()!;
      return Future.value(_isar!);
    }

    // The home screen can start two providers at the same time. Opening Isar
    // twice concurrently throws "instance already open", so share one future.
    return _opening ??= _openInternal().whenComplete(() => _opening = null);
  }

  static Future<Isar> _openInternal() async {
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open(
      [ExpenseSchema, CategorySchema],
      directory: dir.path,
      // BUG-16 fix: only enable inspector in debug builds
      inspector: kDebugMode,
    );

    return _isar!;
  }

  static Future<void> close() async {
    final isar = _isar ??
        (Isar.instanceNames.isNotEmpty ? Isar.getInstance() : null);
    if (isar != null && isar.isOpen) {
      await isar.close(deleteFromDisk: false);
    }
    _isar = null;
  }
}
