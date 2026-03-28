class Team {
  Team({
    required this.teamId,
    required this.teamName,
    this.checkedIn = false,
    this.checkInTime,
    this.hackathonName,
  });

  final String teamId;
  final String teamName;
  final bool checkedIn;
  final String? checkInTime;
  final String? hackathonName;

  Team copyWith({
    String? teamId,
    String? teamName,
    bool? checkedIn,
    String? checkInTime,
    String? hackathonName,
  }) {
    return Team(
      teamId: teamId ?? this.teamId,
      teamName: teamName ?? this.teamName,
      checkedIn: checkedIn ?? this.checkedIn,
      checkInTime: checkInTime ?? this.checkInTime,
      hackathonName: hackathonName ?? this.hackathonName,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'teamId': teamId,
      'teamName': teamName,
      'checkedIn': checkedIn ? 1 : 0,
      'checkInTime': checkInTime,
      'hackathonName': hackathonName,
    };
  }

  factory Team.fromMap(Map<String, Object?> map) {
    return Team(
      teamId: map['teamId'] as String,
      teamName: map['teamName'] as String,
      checkedIn: (map['checkedIn'] as int? ?? 0) == 1,
      checkInTime: map['checkInTime'] as String?,
      hackathonName: map['hackathonName'] as String?,
    );
  }
}
