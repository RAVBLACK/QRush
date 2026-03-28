import 'package:flutter/material.dart';

import '../models/team.dart';
import '../services/database_service.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_palette.dart';

class ArchivedDataScreen extends StatefulWidget {
  const ArchivedDataScreen({super.key});

  @override
  State<ArchivedDataScreen> createState() => _ArchivedDataScreenState();
}

class _ArchivedDataScreenState extends State<ArchivedDataScreen> {
  final _db = DatabaseService.instance;
  final _pdfService = PdfReportService();

  String? _selectedHackathon;
  List<String> _hackathons = const [];
  List<Team> _teams = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHackathons();
  }

  Future<void> _loadHackathons() async {
    setState(() => _loading = true);
    final hackathons = await _db.getArchivedHackathons();

    String? selected = _selectedHackathon;
    if (selected == null && hackathons.isNotEmpty) {
      selected = hackathons.first;
    }

    List<Team> teams = const [];
    if (selected != null) {
      teams = await _db.getArchivedTeamsByHackathon(selected);
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _hackathons = hackathons;
      _selectedHackathon = selected;
      _teams = teams;
      _loading = false;
    });
  }

  Future<void> _selectHackathon(String? name) async {
    if (name == null) {
      return;
    }

    setState(() => _loading = true);
    final teams = await _db.getArchivedTeamsByHackathon(name);
    if (!mounted) {
      return;
    }

    setState(() {
      _selectedHackathon = name;
      _teams = teams;
      _loading = false;
    });
  }

  Future<void> _downloadArchivedReport() async {
    final selected = _selectedHackathon;
    if (selected == null || _teams.isEmpty) {
      _showMessage('No archived hackathon selected');
      return;
    }

    final path = await _pdfService.saveArchivedCheckInReport(_teams, hackathonName: selected);
    _showMessage('Archived report saved at $path');
  }

  Future<void> _shareArchivedReport() async {
    final selected = _selectedHackathon;
    if (selected == null || _teams.isEmpty) {
      _showMessage('No archived hackathon selected');
      return;
    }

    await _pdfService.shareArchivedCheckInReport(_teams, hackathonName: selected);
    _showMessage('Share sheet opened');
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
    final checkedCount = _teams.where((t) => t.checkedIn).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Archived Hackathons')),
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppPalette.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppPalette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Select archived hackathon', style: TextStyle(color: AppPalette.textPrimary)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedHackathon,
                        items: _hackathons
                            .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                            .toList(),
                        onChanged: _selectHackathon,
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          isDense: true,
                          fillColor: AppPalette.cardSoft,
                          filled: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Teams: ${_teams.length} • Checked-in: $checkedCount', style: const TextStyle(color: AppPalette.textSecondary)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _teams.isEmpty ? null : _downloadArchivedReport,
                              icon: const Icon(Icons.download),
                              label: const Text('Download PDF'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppPalette.textPrimary,
                                side: const BorderSide(color: AppPalette.border),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _teams.isEmpty ? null : _shareArchivedReport,
                              icon: const Icon(Icons.share),
                              style: FilledButton.styleFrom(backgroundColor: AppPalette.accent),
                              label: const Text('Share PDF'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _teams.isEmpty
                          ? const Center(child: Text('No archived data found yet.', style: TextStyle(color: AppPalette.textSecondary)))
                          : ListView.builder(
                              itemCount: _teams.length,
                              itemBuilder: (context, index) {
                                final team = _teams[index];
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
                                    subtitle: Text(
                                      team.checkedIn
                                          ? 'Checked-in at ${team.checkInTime ?? '-'}'
                                          : 'Not checked-in',
                                      style: const TextStyle(color: AppPalette.textSecondary),
                                    ),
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
            'QRush Archive Viewer',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppPalette.textSecondary, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
