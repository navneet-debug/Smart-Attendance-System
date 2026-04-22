class LectureModel {
  final String id;
  final String subject;
  final String classroomName;
  final String date;
  final String startTime;
  final String endTime;

  LectureModel({
    required this.id,
    required this.subject,
    required this.classroomName,
    required this.date,
    required this.startTime,
    required this.endTime,
  });

  factory LectureModel.fromMap(String id, Map<String, dynamic> data) {
    print("KEYS: ${data.keys}");

    return LectureModel(
      id: id,
      subject: data['subject']?.toString() ?? '',
      classroomName: data['classroomName']?.toString() ?? '',
      date: data['date']?.toString() ?? '',
      startTime: data['startTime']?.toString() ?? '',
      endTime: data['endTime']?.toString() ?? '',
    );
  }
}