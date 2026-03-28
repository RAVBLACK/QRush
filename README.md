# QRush

QRush is an offline QR-based hackathon check-in app built with Flutter.

## What It Does

- Import teams from CSV and auto-generate team IDs (`T01`, `T02`, ...)
- Generate team QR pages (one page per team) as PDF
- Scan QR codes for real-time check-in
- Prevent duplicate check-ins
- Export active and archived check-in reports as PDF
- Archive old hackathons and switch to a new active hackathon
- Show live check-in preview without exporting reports

## Core Feature Logic

### 1. CSV Import
- User selects a CSV file from device storage.
- CSV parser extracts team names (email is optional and ignored in current schema).
- App creates team IDs in sequence and stores rows in local SQLite.

### 2. QR Generation
- QR value is only the `teamId` (example: `T07`).
- A QR PDF is generated with:
	- Hackathon name
	- Team name
	- Team ID
	- QR code

### 3. Scanner + Check-in
- Scanner reads `teamId` from QR.
- Lookup happens in SQLite for current active hackathon.
- Outcomes:
	- Team not found -> Invalid QR
	- Not checked-in -> show details + Check-in button
	- Already checked-in -> show saved timestamp
- On successful check-in:
	- `checkedIn = true`
	- `checkInTime = now`
	- Beep + haptic feedback

### 4. Duplicate Prevention
- Database update uses a guarded condition (`checkedIn = 0`) so same team cannot be checked in twice.

### 5. Archive + Reset
- Current hackathon rows are copied into archive table.
- Active table is reset for new hackathon.
- Archived hackathons can be opened later and exported as PDF.

## Project Structure

- `lib/services/database_service.dart`: SQLite setup, active hackathon state, archive/reset logic
- `lib/services/csv_import_service.dart`: CSV parsing
- `lib/services/scanner_handler_service.dart`: scan result handling + check-in flow
- `lib/services/pdf_report_service.dart`: all PDF generation/export/share
- `lib/screens/`: UI screens (home, setup, scan, check-in, archive)

## Dependencies and Why They Are Used

- `sqflite`: local SQLite database for offline data
- `sqflite_common_ffi_web`: SQLite support on Flutter web
- `mobile_scanner`: camera QR scanning
- `file_picker`: picking CSV from local storage
- `csv`: parsing CSV file content
- `pdf`: building QR and report PDFs
- `printing`: share/export PDF files
- `qr_flutter`: on-screen QR rendering
- `flutter_ringtone_player`: fixed check-in beep sound
- `path_provider`: file storage directory paths
- `path`: safe path joins
- `flutter_launcher_icons`: app icon generation from logo asset

## Assets

- Logo: `assets/branding/logo.png`
- Check-in beep: `assets/sounds/checkin_beep.wav`

## Run

```bash
flutter pub get
flutter run -d <device_id>
```

For some USB debug setups on Windows:

```bash
flutter run -d <device_id> --no-dds
```

## Troubleshooting

- Device not detected:
	- Enable USB debugging on phone
	- Accept RSA authorization prompt
	- Run `flutter devices`
- Debug run fails with DDS error:
	- Use `flutter run -d <device_id> --no-dds`
- Check-in beep not playing:
	- Confirm file path is `assets/sounds/checkin_beep.wav`
	- Verify phone media volume is not muted

## Notes

- App is designed for fast event-day operation and fully offline usage.
- Minimal manual steps: import once, scan continuously, export when needed. 

## Developed by Rakesh