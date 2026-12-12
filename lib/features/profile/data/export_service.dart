import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';

import '../../../core/backend/cloud_api.dart';
import '../../expenses/domain/expense_repository.dart';
import '../domain/csv_export.dart';

abstract interface class CsvFileSaver {
  Future<bool> save(String filename, Uint8List bytes);
}

class DocumentCsvSaver implements CsvFileSaver {
  @override
  Future<bool> save(String filename, Uint8List bytes) async =>
      await FlutterFileDialog.saveFile(
        params: SaveFileDialogParams(
          data: bytes,
          fileName: filename,
          mimeTypesFilter: const ['text/csv'],
        ),
      ) !=
      null;
}

final csvFileSaverProvider = Provider<CsvFileSaver>(
  (ref) => DocumentCsvSaver(),
);

class ExportService {
  ExportService(this.repository, this.api, this.saver);
  final ExpenseRepository repository;
  final CloudApi api;
  final CsvFileSaver saver;
  Future<bool> export(String owner, {required bool zeroDays}) async {
    if (api.userId != owner) {
      throw const CloudFailure('Sign in to export your records.');
    }
    final ledger = await repository.load();
    if (api.userId != owner) {
      throw const CloudFailure('Your account changed. Export cancelled.');
    }
    final bytes = zeroDays
        ? exportZeroDaysCsv(ledger, owner)
        : exportExpensesCsv(ledger, owner);
    return saver.save(
      zeroDays ? 'outflow-zero-spending.csv' : 'outflow-expenses.csv',
      bytes,
    );
  }
}
