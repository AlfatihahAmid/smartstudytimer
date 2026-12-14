class QRStudyTemplate {
  final String subject;
  final int durationMinutes;
  final String type;

  QRStudyTemplate({
    required this.subject,
    required this.durationMinutes,
    this.type = 'study',
  });

  String toQRString() {
    return 'STUDY|$subject|$durationMinutes|$type';
  }

  factory QRStudyTemplate.fromQRString(String data) {
    final parts = data.split('|');
    if (parts.length >= 3 && parts[0] == 'STUDY') {
      return QRStudyTemplate(
        subject: parts[1],
        durationMinutes: int.tryParse(parts[2]) ?? 25,
        type: parts.length > 3 ? parts[3] : 'study',
      );
    }
    return QRStudyTemplate(
      subject: 'Programming',
      durationMinutes: 30,
    );
  }

  String get displayText => '$subject - ${durationMinutes}min';
}