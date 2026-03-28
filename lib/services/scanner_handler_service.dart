import '../models/team.dart';
import 'database_service.dart';

enum ScanResultType {
  invalid,
  readyForCheckIn,
  alreadyCheckedIn,
}

class ScanOutcome {
  ScanOutcome({
    required this.type,
    this.team,
    this.message,
  });

  final ScanResultType type;
  final Team? team;
  final String? message;
}

class ScannerHandlerService {
  ScannerHandlerService({DatabaseService? databaseService})
      : _databaseService = databaseService ?? DatabaseService.instance;

  final DatabaseService _databaseService;

  Future<ScanOutcome> handleScan(String rawValue) async {
    final scannedId = rawValue.trim().toUpperCase();
    if (scannedId.isEmpty) {
      return ScanOutcome(
        type: ScanResultType.invalid,
        message: 'Invalid QR',
      );
    }

    final team = await _databaseService.getTeamById(scannedId);
    if (team == null) {
      return ScanOutcome(
        type: ScanResultType.invalid,
        message: 'Invalid QR',
      );
    }

    if (team.checkedIn) {
      return ScanOutcome(
        type: ScanResultType.alreadyCheckedIn,
        team: team,
        message: 'Already checked-in at ${team.checkInTime ?? '-'}',
      );
    }

    return ScanOutcome(
      type: ScanResultType.readyForCheckIn,
      team: team,
      message: 'Team found',
    );
  }

  Future<ScanOutcome> checkIn(String teamId) async {
    final timestamp = DateTime.now().toIso8601String();
    final updatedTeam = await _databaseService.checkInTeam(teamId, timestamp);

    if (updatedTeam == null) {
      return ScanOutcome(
        type: ScanResultType.invalid,
        message: 'Invalid QR',
      );
    }

    return ScanOutcome(
      type: ScanResultType.alreadyCheckedIn,
      team: updatedTeam,
      message: 'Check-in successful at $timestamp',
    );
  }
}
