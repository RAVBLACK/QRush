import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/team.dart';
import '../services/csv_import_service.dart';
import '../services/database_service.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_palette.dart';

class QrSetupScreen extends StatefulWidget {
  const QrSetupScreen({super.key});

  @override
  State<QrSetupScreen> createState() => _QrSetupScreenState();
}

class _QrSetupScreenState extends State<QrSetupScreen> {
  final _db = DatabaseService.instance;
  final _csvService = CsvImportService();
  final _pdfService = PdfReportService();

  bool _isBusy = false;
  String _activeHackathon = '';
  List<Team> _teams = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final hackathon = await _db.getActiveHackathon();
    final teams = await _db.getAllTeams();
    if (!mounted) {
      return;
    }
    setState(() {
      _activeHackathon = hackathon;
      _teams = teams;
    });
  }

  Future<void> _importCsv() async {
    if (_activeHackathon.trim().isEmpty) {
      _showMessage('Set active hackathon on home screen first');
      return;
    }

    setState(() => _isBusy = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.single;
      final bytes = file.bytes ?? await _readBytesFromPath(file.path);
      if (bytes == null) {
        _showMessage('Could not read file bytes');
        return;
      }

      final names = _csvService.parseTeamNames(bytes);
      if (names.isEmpty) {
        _showMessage('No valid team names in CSV');
        return;
      }

      final teams = <Team>[];
      for (var i = 0; i < names.length; i++) {
        teams.add(
          Team(
            teamId: 'T${(i + 1).toString().padLeft(2, '0')}',
            teamName: names[i],
            hackathonName: _activeHackathon,
          ),
        );
      }

      await _db.replaceTeams(teams, hackathonName: _activeHackathon);
      await _loadData();
      _showMessage('Imported ${teams.length} teams');
    } catch (e) {
      _showMessage('Import failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _saveQrPdf() async {
    if (_teams.isEmpty) {
      _showMessage('Import teams first');
      return;
    }

    setState(() => _isBusy = true);
    try {
      final path = await _pdfService.saveTeamQrBook(
        _teams,
        hackathonName: _activeHackathon,
      );
      _showMessage('Saved QR PDF at $path');
    } catch (e) {
      _showMessage('Save failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _shareQrPdf() async {
    if (_teams.isEmpty) {
      _showMessage('Import teams first');
      return;
    }

    setState(() => _isBusy = true);
    try {
      await _pdfService.shareTeamQrBook(
        _teams,
        hackathonName: _activeHackathon,
      );
      _showMessage('Share sheet opened');
    } catch (e) {
      _showMessage('Share failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<Uint8List?> _readBytesFromPath(String? path) async {
    if (path == null) {
      return null;
    }
    try {
      return await File(path).readAsBytes();
    } catch (_) {
      return null;
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppPalette.cardSoft,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR Setup Section')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppPalette.bgTop, AppPalette.bgBottom],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppPalette.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppPalette.border),
                        ),
                        child: Text(
                          'Hackathon: $_activeHackathon\nTeams loaded: ${_teams.length}',
                          style: const TextStyle(color: AppPalette.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _isBusy ? null : _importCsv,
                        icon: const Icon(Icons.upload_file),
                        style: FilledButton.styleFrom(backgroundColor: AppPalette.accent),
                        label: const Text('Import CSV for Teams'),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isBusy ? null : _saveQrPdf,
                              icon: const Icon(Icons.download),
                              label: const Text('Download QR PDF'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppPalette.textPrimary,
                                side: const BorderSide(color: AppPalette.border),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _isBusy ? null : _shareQrPdf,
                              icon: const Icon(Icons.share),
                              style: FilledButton.styleFrom(backgroundColor: AppPalette.cardSoft),
                              label: const Text('Share QR PDF'),
                            ),
                          ),
                        ],
                      ),
                      if (_isBusy) ...[
                        const SizedBox(height: 10),
                        const Center(child: CircularProgressIndicator()),
                      ],
                      const SizedBox(height: 10),
                      ..._teams.take(10).map(
                        (team) => Card(
                          color: AppPalette.card,
                          child: ListTile(
                            leading: QrImageView(data: team.teamId, size: 44),
                            title: Text(team.teamName, style: const TextStyle(color: AppPalette.textPrimary)),
                            subtitle: Text(team.teamId, style: const TextStyle(color: AppPalette.textSecondary)),
                          ),
                        ),
                      ),
                      if (_teams.length > 10)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'Showing first 10 teams. PDF includes all.',
                            style: TextStyle(color: AppPalette.textSecondary),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(10),
          child: Text(
            'QRush • QR Setup',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppPalette.textSecondary, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
