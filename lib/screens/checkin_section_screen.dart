import 'dart:async';

import 'package:flutter/material.dart';

import '../models/team.dart';
import '../services/database_service.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_palette.dart';
import 'scanner_screen.dart';

class CheckInSectionScreen extends StatefulWidget {
  const CheckInSectionScreen({super.key});

  @override
  State<CheckInSectionScreen> createState() => _CheckInSectionScreenState();
}

class _CheckInSectionScreenState extends State<CheckInSectionScreen> {
  final _db = DatabaseService.instance;
  final _pdfService = PdfReportService();

  bool _isBusy = false;
  String _activeHackathon = '';
  int _teams = 0;
  int _checked = 0;
  int _archived = 0;
  List<Team> _previewTeams = const [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _refreshData();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      _refreshPreviewOnly();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refreshData() async {
    final active = await _db.getActiveHackathon();
    final teams = await _db.getTeamCount();
    final checked = await _db.getCheckedInCount();
    final archived = await _db.getArchivedRecordCount();
    final preview = await _db.getAllTeams();

    if (!mounted) {
      return;
    }
    setState(() {
      _activeHackathon = active;
      _teams = teams;
      _checked = checked;
      _archived = archived;
      _previewTeams = preview;
    });
  }

  Future<void> _refreshPreviewOnly() async {
    if (_isBusy) {
      return;
    }
    final preview = await _db.getAllTeams();
    final checked = await _db.getCheckedInCount();
    if (!mounted) {
      return;
    }
    setState(() {
      _previewTeams = preview;
      _checked = checked;
    });
  }

  Future<void> _saveReport() async {
    final teams = await _db.getAllTeams();
    if (teams.isEmpty) {
      _showMessage('No teams found');
      return;
    }

    setState(() => _isBusy = true);
    try {
      final path = await _pdfService.saveCheckInReport(teams);
      _showMessage('Report saved at $path');
    } catch (e) {
      _showMessage('Save failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _shareReport() async {
    final teams = await _db.getAllTeams();
    if (teams.isEmpty) {
      _showMessage('No teams found');
      return;
    }

    setState(() => _isBusy = true);
    try {
      await _pdfService.shareCheckInReport(teams);
      _showMessage('Share sheet opened');
    } catch (e) {
      _showMessage('Share failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _resetWithArchive() async {
    final controller = TextEditingController();
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Start New Hackathon'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'New Hackathon Name',
              hintText: 'Example: QRush 2026 Finals',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF09637E)),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Archive and Switch'),
            ),
          ],
        );
      },
    );

    if (shouldReset != true) {
      return;
    }

    final newName = controller.text.trim().isEmpty
        ? 'Hackathon ${DateTime.now().year}'
        : controller.text.trim();

    setState(() => _isBusy = true);
    try {
      final archivedCount = await _db.archiveAndResetCurrentData(hackathonName: _activeHackathon);
      await _db.setActiveHackathon(newName);
      await _refreshData();
      _showMessage('Archived $archivedCount rows. Active hackathon: $newName');
    } catch (e) {
      _showMessage('Reset failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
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
      appBar: AppBar(title: const Text('Scanning + Reports Section')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppPalette.bgTop, AppPalette.bgBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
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
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text('Hackathon: $_activeHackathon', style: const TextStyle(color: AppPalette.textPrimary, fontWeight: FontWeight.w700)),
                      Text('Teams: $_teams', style: const TextStyle(color: AppPalette.textSecondary)),
                      Text('Checked-in: $_checked', style: const TextStyle(color: AppPalette.textSecondary)),
                      Text('Archived rows: $_archived', style: const TextStyle(color: AppPalette.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _isBusy
                      ? null
                      : () async {
                          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ScannerScreen()));
                          await _refreshData();
                        },
                  icon: const Icon(Icons.qr_code_scanner),
                  style: FilledButton.styleFrom(backgroundColor: AppPalette.accent),
                  label: const Text('Start Live Scanning'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isBusy ? null : _saveReport,
                        icon: const Icon(Icons.download),
                        label: const Text('Download Report'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppPalette.textPrimary,
                          side: const BorderSide(color: AppPalette.border),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isBusy ? null : _shareReport,
                        icon: const Icon(Icons.share),
                        style: FilledButton.styleFrom(backgroundColor: AppPalette.cardSoft),
                        label: const Text('Share Report'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _isBusy ? null : _resetWithArchive,
                  icon: const Icon(Icons.restart_alt),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1D6F83), foregroundColor: AppPalette.textPrimary),
                  label: const Text('Archive Current and Start New Hackathon'),
                ),
                if (_isBusy) ...[
                  const SizedBox(height: 10),
                  const Center(child: CircularProgressIndicator()),
                ],
                const SizedBox(height: 8),
                const Text('Live Team Preview', style: TextStyle(color: AppPalette.textPrimary, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Expanded(
                  child: _previewTeams.isEmpty
                      ? const Center(child: Text('No team data in this hackathon yet.', style: TextStyle(color: AppPalette.textSecondary)))
                      : ListView.builder(
                          itemCount: _previewTeams.length,
                          itemBuilder: (context, index) {
                            final team = _previewTeams[index];
                            return Card(
                              color: AppPalette.card,
                              child: ListTile(
                                leading: Icon(
                                  team.checkedIn ? Icons.check_circle : Icons.pending,
                                  color: team.checkedIn
                                      ? AppPalette.accent2
                                      : AppPalette.textSecondary,
                                ),
                                title: Text('${team.teamName} (${team.teamId})', style: const TextStyle(color: AppPalette.textPrimary)),
                                subtitle: Text(team.checkedIn
                                    ? 'Checked-in at ${team.checkInTime ?? '-'}'
                                    : 'Not checked-in', style: const TextStyle(color: AppPalette.textSecondary)),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(10),
          child: Text(
            'QRush • Live preview refreshes automatically',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppPalette.textSecondary, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
