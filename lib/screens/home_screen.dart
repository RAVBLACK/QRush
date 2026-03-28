import 'package:flutter/material.dart';

import '../services/database_service.dart';
import '../theme/app_palette.dart';
import 'archived_data_screen.dart';
import 'checkin_section_screen.dart';
import 'qr_setup_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseService.instance;
  final _hackathonController = TextEditingController();

  int _totalTeams = 0;
  int _checkedInCount = 0;
  int _archivedCount = 0;
  String _activeHackathon = '';
  List<String> _knownHackathons = const [];
  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  @override
  void dispose() {
    _hackathonController.dispose();
    super.dispose();
  }

  Future<void> _loadHomeData() async {
    final total = await _db.getTeamCount();
    final checked = await _db.getCheckedInCount();
    final archived = await _db.getArchivedRecordCount();
    final activeHackathon = await _db.getActiveHackathon();
    final knownHackathons = await _db.getKnownHackathons();

    if (!mounted) {
      return;
    }

    _hackathonController.text = activeHackathon;
    setState(() {
      _totalTeams = total;
      _checkedInCount = checked;
      _archivedCount = archived;
      _activeHackathon = activeHackathon;
      _knownHackathons = knownHackathons;
    });
  }

  Future<void> _saveActiveHackathon() async {
    final name = _hackathonController.text.trim();
    if (name.isEmpty) {
      _showMessage('Enter a hackathon name first');
      return;
    }

    await _db.setActiveHackathon(name);
    await _loadHomeData();
    _showMessage('Active hackathon set to $name');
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

  Future<void> _openQrSection() async {
    if (_activeHackathon.trim().isEmpty) {
      _showMessage('Set hackathon name before opening sections');
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const QrSetupScreen()));
    await _loadHomeData();
  }

  Future<void> _openScanSection() async {
    if (_activeHackathon.trim().isEmpty) {
      _showMessage('Set hackathon name before opening sections');
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CheckInSectionScreen()));
    await _loadHomeData();
  }

  Future<void> _openArchive() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ArchivedDataScreen()));
    await _loadHomeData();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppPalette.bgTop, AppPalette.bgBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(14, 10, 14, 10 + bottomInset),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppPalette.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppPalette.border),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                'assets/branding/logo.png',
                                width: 52,
                                height: 52,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stack) {
                                  return Container(
                                    width: 52,
                                    height: 52,
                                    alignment: Alignment.center,
                                    color: AppPalette.cardSoft,
                                    child: const Icon(Icons.qr_code_2, color: AppPalette.textPrimary),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'QRush',
                                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppPalette.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppPalette.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppPalette.border),
                        ),
                        child: Column(
                          children: [
                            TextField(
                              controller: _hackathonController,
                              decoration: InputDecoration(
                                labelText: 'Active Hackathon Name',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                isDense: true,
                                labelStyle: const TextStyle(color: AppPalette.textSecondary),
                                fillColor: AppPalette.cardSoft,
                                filled: true,
                              ),
                              style: const TextStyle(color: AppPalette.textPrimary),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: _saveActiveHackathon,
                                    icon: const Icon(Icons.save),
                                    style: FilledButton.styleFrom(backgroundColor: AppPalette.accent),
                                    label: const Text('Set Active'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    initialValue: _knownHackathons.contains(_activeHackathon) ? _activeHackathon : null,
                                    hint: const Text('Quick select'),
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                      isDense: true,
                                      fillColor: AppPalette.cardSoft,
                                      filled: true,
                                    ),
                                    items: _knownHackathons
                                        .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                                        .toList(),
                                    onChanged: (value) async {
                                      if (value == null) {
                                        return;
                                      }
                                      _hackathonController.text = value;
                                      await _db.setActiveHackathon(value);
                                      await _loadHomeData();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppPalette.cardSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppPalette.border),
                        ),
                        child: Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          children: [
                            Text('Teams: $_totalTeams', style: const TextStyle(color: AppPalette.textPrimary)),
                            Text('Checked-in: $_checkedInCount', style: const TextStyle(color: AppPalette.textPrimary)),
                            Text('Archived rows: $_archivedCount', style: const TextStyle(color: AppPalette.textPrimary)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Operations',
                        style: TextStyle(
                          color: AppPalette.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _SectionCard(
                        title: 'QR Setup Section',
                        description: 'Import CSV and generate team QR pages',
                        icon: Icons.qr_code_2,
                        onTap: _openQrSection,
                      ),
                      const SizedBox(height: 10),
                      _SectionCard(
                        title: 'Scanning + Reports Section',
                        description: 'Live scan, check-in, and report generation',
                        icon: Icons.qr_code_scanner,
                        onTap: _openScanSection,
                      ),
                      const SizedBox(height: 10),
                      _SectionCard(
                        title: 'Archived Hackathons',
                        description: 'Open past hackathon records and review teams',
                        icon: Icons.archive,
                        onTap: _openArchive,
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppPalette.card.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppPalette.border),
                        ),
                        child: const Text(
                          'Tip: Set hackathon name first, then import teams and start scanning.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppPalette.textSecondary, fontSize: 12.5),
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
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 8 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: AppPalette.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppPalette.border, width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppPalette.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppPalette.textPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppPalette.textPrimary)),
                    const SizedBox(height: 3),
                    Text(description, style: const TextStyle(color: AppPalette.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppPalette.textPrimary),
            ],
          ),
        ),
      ),
    );
  }
}
