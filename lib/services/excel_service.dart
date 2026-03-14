import 'dart:io';
import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';

import '../models/merpati.dart';
import 'db_helper.dart';

class ExcelService {
  static Future<void> exportToExcel(BuildContext context) async {
    try {
      // First, we might need to request storage permissions on Android.
      if (Platform.isAndroid) {
        var status = await Permission.storage.status;
        if (!status.isGranted) {
          await Permission.storage.request();
        }
        // For Android 13+, photos/videos/audio permissions or manageExternalStorage might be required,
        // but let's try basic storage first.
      }

      // Fetch all pigeons from DB
      List<Merpati> merpatiList = await DbHelper.instance.getAllMerpati();

      // Create Excel document
      var excel = Excel.createExcel();
      var sheet = excel[excel.getDefaultSheet() ?? 'Sheet1'];

      // Header row
      sheet.appendRow([
        TextCellValue('id'),
        TextCellValue('nama'),
        TextCellValue('ring'),
        TextCellValue('id_bapak'),
        TextCellValue('id_ibu'),
        TextCellValue('jenis_kelamin'),
        TextCellValue('tanggal_menetas'),
        TextCellValue('warna'),
        TextCellValue('status'),
        TextCellValue('catatan_silsilah_luar'),
        TextCellValue('bapak_luar'),
        TextCellValue('ibu_luar'),
      ]);

      // Insert data
      for (var m in merpatiList) {
        sheet.appendRow([
          TextCellValue(m.id?.toString() ?? ''),
          TextCellValue(m.nama),
          TextCellValue(m.ring ?? ''),
          TextCellValue(m.idBapak?.toString() ?? ''),
          TextCellValue(m.idIbu?.toString() ?? ''),
          TextCellValue(m.jenisKelamin),
          TextCellValue(m.tanggalMenetas),
          TextCellValue(m.warna),
          TextCellValue(m.status ?? ''),
          TextCellValue(m.catatanSilsilahLuar ?? ''),
          TextCellValue(m.bapakLuar ?? ''),
          TextCellValue(m.ibuLuar ?? ''),
        ]);
      }

      // Format filename with current date
      final String dateStr = DateFormat('yyyy_MM_dd').format(DateTime.now());
      final String fileName = 'silsilah_$dateStr.xlsx';

      // Find the Download directory
      Directory? directory;
      if (Platform.isAndroid) {
        // Fallback or explicit for Android Download folder
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) {
          directory = await getExternalStorageDirectory();
        }
      } else {
        directory = await getDownloadsDirectory();
      }

      if (directory != null) {
        final String path = '${directory.path}/$fileName';
        final List<int>? fileBytes = excel.save();
        
        if (fileBytes != null) {
          // Write to file
          File(path)
            ..createSync(recursive: true)
            ..writeAsBytesSync(fileBytes);

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Berhasil ekspor ke: $path'),
                backgroundColor: Colors.green,
              ),
            );
          }
        }
      } else {
        throw Exception("Gagal menemukan folder Download.");
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengekspor: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  static Future<void> importFromExcel(BuildContext context) async {
    try {
      // Pick file
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        var bytes = file.readAsBytesSync();
        var excel = Excel.decodeBytes(bytes);

        int successCount = 0;
        int duplicateCount = 0;

        // Load existing IDs and Rings to prevent duplicates
        List<Merpati> existingList = await DbHelper.instance.getAllMerpati();
        Set<int> existingIds = existingList.where((e) => e.id != null).map((e) => e.id!).toSet();
        Set<String> existingRings = existingList
            .where((e) => e.ring != null && e.ring!.isNotEmpty)
            .map((e) => e.ring!.toLowerCase().trim())
            .toSet();

        for (var table in excel.tables.keys) {
          var sheet = excel.tables[table]!;
          
          // Start from index 1 to skip header row
          for (int i = 1; i < sheet.maxRows; i++) {
            var row = sheet.row(i);
            if (row.isEmpty) continue;

            // Safe value extractor
            String getStr(int colIndex) {
              if (colIndex >= row.length) return '';
              var cellValue = row[colIndex]?.value;
              return cellValue?.toString() ?? '';
            }

            String idStr = getStr(0).trim();
            String namaStr = getStr(1).trim();
            String ringStr = getStr(2).trim();
            String idBapakStr = getStr(3).trim();
            String idIbuStr = getStr(4).trim();
            String jkStr = getStr(5).trim();
            String tglStr = getStr(6).trim();
            String warnaStr = getStr(7).trim();
            String statusStr = getStr(8).trim();
            String catatanStr = getStr(9).trim();
            String bapakLuarStr = getStr(10).trim();
            String ibuLuarStr = getStr(11).trim();

            // Minimal validation
            if (namaStr.isEmpty) continue;

            int? id = int.tryParse(idStr);
            String normalizedRing = ringStr.toLowerCase();

            // Duplicate validation
            if ((id != null && existingIds.contains(id)) || existingRings.contains(normalizedRing)) {
              duplicateCount++;
              continue;
            }

            Merpati m = Merpati(
              id: id,
              nama: namaStr,
              ring: ringStr,
              idBapak: int.tryParse(idBapakStr),
              idIbu: int.tryParse(idIbuStr),
              jenisKelamin: jkStr.isEmpty ? 'Jantan' : jkStr, // default fallback
              tanggalMenetas: tglStr.isEmpty ? DateFormat('dd-MM-yyyy').format(DateTime.now()) : tglStr,
              warna: warnaStr.isEmpty ? '-' : warnaStr,
              status: statusStr.isEmpty ? null : statusStr,
              catatanSilsilahLuar: catatanStr.isEmpty ? null : catatanStr,
              bapakLuar: bapakLuarStr.isEmpty ? null : bapakLuarStr,
              ibuLuar: ibuLuarStr.isEmpty ? null : ibuLuarStr,
            );

            // Insert into Database
            await DbHelper.instance.createMerpati(m);

            if (id != null) existingIds.add(id);
            existingRings.add(normalizedRing);
            successCount++;
          }
        }

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Impor Selesai! $successCount Data ditambahkan. $duplicateCount Duplikat diabaikan.'),
              backgroundColor: Colors.blue,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan saat impor: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
