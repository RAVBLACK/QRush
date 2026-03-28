import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/scanner_handler_service.dart';
import '../theme/app_palette.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final _handler = ScannerHandlerService();
  final _beepPlayer = AudioPlayer();

  bool _isProcessing = false;
    @override
    void initState() {
      super.initState();
      _configureBeepPlayer();
    }

    Future<void> _configureBeepPlayer() async {
      await _beepPlayer.setPlayerMode(PlayerMode.lowLatency);
      await _beepPlayer.setReleaseMode(ReleaseMode.stop);
      await _beepPlayer.setSource(AssetSource('branding/checkin_beep.wav'));
    }

  String? _lastTeamId;
  ScanOutcome? _outcome;
  bool _justCheckedIn = false;

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) {
      return;
    }

    final barcode = capture.barcodes.firstOrNull;
    final raw = barcode?.rawValue;
    if (raw == null || raw.trim().isEmpty) {
      return;
    }

    _isProcessing = true;
    final outcome = await _handler.handleScan(raw);

    if (!mounted) {
      return;
    }

    setState(() {
      _outcome = outcome;
      _justCheckedIn = false;
      _lastTeamId = outcome.team?.teamId;
    });

    _isProcessing = false;
  }

  Future<void> _checkInCurrent() async {
    final teamId = _lastTeamId;
    if (teamId == null) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    final outcome = await _handler.checkIn(teamId);

    if (!mounted) {
      return;
    }

    if (outcome.type == ScanResultType.alreadyCheckedIn) {
      await _beepPlayer.stop();
      await _beepPlayer.play(AssetSource('branding/checkin_beep.wav'), volume: 1.0);
      await HapticFeedback.mediumImpact();
    }

    setState(() {
      _outcome = outcome;
      _justCheckedIn = true;
      _isProcessing = false;
    });
  }

  @override
  void dispose() {
    _scannerController.dispose();
    _beepPlayer.dispose();
    super.dispose();
  }

  Color _resultColor() {
    if (_outcome == null) {
      return AppPalette.card;
    }

    switch (_outcome!.type) {
      case ScanResultType.invalid:
        return const Color(0xFF0A3A49);
      case ScanResultType.readyForCheckIn:
        return AppPalette.card;
      case ScanResultType.alreadyCheckedIn:
        return _justCheckedIn ? const Color(0xFF0E6074) : const Color(0xFF0A3A49);
    }
  }

  String _statusText() {
    if (_outcome == null) {
      return 'Scan a team QR code';
    }
    return _outcome!.message ?? 'Ready';
  }

  @override
  Widget build(BuildContext context) {
    final team = _outcome?.team;
    final canCheckIn = _outcome?.type == ScanResultType.readyForCheckIn;

    return Scaffold(
      appBar: AppBar(title: const Text('Live Scanner')),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppPalette.bgTop, AppPalette.bgBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: MobileScanner(
                      controller: _scannerController,
                      onDetect: _onDetect,
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: _resultColor(),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _statusText(),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppPalette.textPrimary),
                        ),
                        const SizedBox(height: 10),
                        if (team != null) ...[
                          Text('Team ID: ${team.teamId}', style: const TextStyle(color: AppPalette.textPrimary)),
                          const SizedBox(height: 4),
                          Text('Team Name: ${team.teamName}', style: const TextStyle(color: AppPalette.textPrimary)),
                          const SizedBox(height: 4),
                          Text('Check-in time: ${team.checkInTime ?? '-'}', style: const TextStyle(color: AppPalette.textSecondary)),
                        ],
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _outcome = null;
                                    _lastTeamId = null;
                                    _justCheckedIn = false;
                                  });
                                },
                                icon: const Icon(Icons.refresh),
                                label: const Text('Clear Result'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: canCheckIn && !_isProcessing ? _checkInCurrent : null,
                                icon: const Icon(Icons.check_circle),
                                style: FilledButton.styleFrom(backgroundColor: AppPalette.accent),
                                label: const Text('Check-in'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.all(10),
          child: Text(
            'QRush • Scanner',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppPalette.textSecondary, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
