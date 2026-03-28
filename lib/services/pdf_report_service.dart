import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/team.dart';

class PdfReportService {
  Future<String> saveCheckInReport(List<Team> teams) async {
    final bytes = await _buildCheckInPdf(teams);
    return _savePdfFile('hackathon_checkin_report', bytes);
  }

  Future<void> shareCheckInReport(List<Team> teams) async {
    final bytes = await _buildCheckInPdf(teams);
    await Printing.sharePdf(bytes: bytes, filename: 'hackathon_checkin_report.pdf');
  }

  Future<String> saveArchivedCheckInReport(
    List<Team> teams, {
    required String hackathonName,
  }) async {
    final bytes = await _buildCheckInPdf(teams, hackathonName: hackathonName, archived: true);
    return _savePdfFile('archived_checkin_report', bytes);
  }

  Future<void> shareArchivedCheckInReport(
    List<Team> teams, {
    required String hackathonName,
  }) async {
    final bytes = await _buildCheckInPdf(teams, hackathonName: hackathonName, archived: true);
    await Printing.sharePdf(bytes: bytes, filename: 'archived_checkin_report.pdf');
  }

  Future<String> saveTeamQrBook(List<Team> teams, {required String hackathonName}) async {
    final bytes = await _buildTeamQrPdf(teams, hackathonName: hackathonName);
    return _savePdfFile('team_qr_book', bytes);
  }

  Future<void> shareTeamQrBook(List<Team> teams, {required String hackathonName}) async {
    final bytes = await _buildTeamQrPdf(teams, hackathonName: hackathonName);
    await Printing.sharePdf(bytes: bytes, filename: 'team_qr_book.pdf');
  }

  Future<Uint8List> _buildCheckInPdf(
    List<Team> teams, {
    String? hackathonName,
    bool archived = false,
  }) async {
    final doc = pw.Document();

    final heading = archived
        ? 'Archived Check-in Report - ${hackathonName ?? 'Hackathon'}'
        : 'Hackathon Check-in Report';

    doc.addPage(
      pw.MultiPage(
        build: (context) {
          return [
            pw.Header(level: 0, child: pw.Text(heading)),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: const ['Team ID', 'Team Name', 'Status', 'Check-in Time'],
              data: teams
                  .map(
                    (team) => [
                      team.teamId,
                      team.teamName,
                      team.checkedIn ? 'Checked-in' : 'Pending',
                      team.checkInTime ?? '-',
                    ],
                  )
                  .toList(),
            ),
          ];
        },
      ),
    );

    return doc.save();
  }

  Future<Uint8List> _buildTeamQrPdf(
    List<Team> teams, {
    required String hackathonName,
  }) async {
    final doc = pw.Document();

    for (final team in teams) {
      doc.addPage(
        pw.Page(
          build: (context) {
            return pw.Center(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.Text(
                    hackathonName,
                    style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 26),
                  pw.Text(team.teamName, style: pw.TextStyle(fontSize: 22)),
                  pw.SizedBox(height: 12),
                  pw.Text('Team ID: ${team.teamId}', style: const pw.TextStyle(fontSize: 18)),
                  pw.SizedBox(height: 26),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: team.teamId,
                    width: 240,
                    height: 240,
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    return doc.save();
  }

  Future<String> _savePdfFile(String prefix, Uint8List bytes) async {
    final dir = await getApplicationDocumentsDirectory();
    final now = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/${prefix}_$now.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }
}
