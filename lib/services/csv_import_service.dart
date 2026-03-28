import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';

class CsvImportService {
  // Parses CSV bytes and extracts non-empty team names.
  List<String> parseTeamNames(Uint8List bytes) {
    final csvText = utf8.decode(bytes, allowMalformed: true);
    final rows = const CsvToListConverter(eol: '\n').convert(csvText);

    if (rows.isEmpty) {
      return <String>[];
    }

    final names = <String>[];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) {
        continue;
      }

      final firstCell = row.first.toString().trim();
      if (firstCell.isEmpty) {
        continue;
      }

      // Skip a probable header row like: Team Name,Email
      if (i == 0 && firstCell.toLowerCase().contains('team')) {
        continue;
      }

      names.add(firstCell);
    }

    return names;
  }
}
