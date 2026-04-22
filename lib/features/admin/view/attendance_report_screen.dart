import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';

class AttendanceReportScreen extends StatefulWidget {
  const AttendanceReportScreen({super.key});

  @override
  State<AttendanceReportScreen> createState() =>
      _AttendanceReportScreenState();
}

class _AttendanceReportScreenState
    extends State<AttendanceReportScreen> {

  String? selectedSubject;

  Future<List<String>> fetchSubjects() async {
    final snapshot =
    await FirebaseFirestore.instance
        .collection('lectures')
        .get();

    return snapshot.docs
        .map((doc) => doc['subject'] as String)
        .toSet()
        .toList();
  }

  Future<Map<String, dynamic>> calculateAttendance() async {

    Query lecturesQuery =
    FirebaseFirestore.instance.collection('lectures');

    if (selectedSubject != null) {
      lecturesQuery = lecturesQuery.where(
          'subject',
          isEqualTo: selectedSubject);
    }

    final lecturesSnapshot =
    await lecturesQuery.get();

    final attendanceSnapshot =
    await FirebaseFirestore.instance
        .collection('attendance')
        .get();

    final lectureIds =
    lecturesSnapshot.docs.map((e) => e.id).toList();

    int totalLectures = lectureIds.length;

    Map<String, int> studentPresentCount = {};

    for (var doc in attendanceSnapshot.docs) {
      final data = doc.data();

      if (!lectureIds.contains(data['lectureId'])) continue;

      final student =
          data['studentEmail'] ?? data['studentId'];

      studentPresentCount[student] =
          (studentPresentCount[student] ?? 0) + 1;
    }

    Map<String, double> percentages = {};

    studentPresentCount.forEach((student, present) {
      percentages[student] =
      totalLectures == 0
          ? 0
          : (present / totalLectures) * 100;
    });

    return {
      "totalLectures": totalLectures,
      "percentages": percentages
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Attendance Analytics"),
      ),
      body: FutureBuilder<List<String>>(
        future: fetchSubjects(),
        builder: (context, subjectSnapshot) {

          if (!subjectSnapshot.hasData) {
            return const Center(
                child: CircularProgressIndicator());
          }

          final subjects = subjectSnapshot.data!;

          return Column(
            children: [

              /// 🔽 Subject Dropdown
              Padding(
                padding: const EdgeInsets.all(12),
                child: DropdownButtonFormField<String>(
                  value: selectedSubject,
                  hint: const Text("Select Subject"),
                  items: subjects
                      .map((subject) =>
                      DropdownMenuItem(
                        value: subject,
                        child: Text(subject),
                      ))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedSubject = value;
                    });
                  },
                ),
              ),

              Expanded(
                child: FutureBuilder<Map<String, dynamic>>(
                  future: calculateAttendance(),
                  builder: (context, snapshot) {

                    if (!snapshot.hasData) {
                      return const Center(
                          child:
                          CircularProgressIndicator());
                    }

                    final percentages =
                    snapshot.data!['percentages']
                    as Map<String, double>;

                    if (percentages.isEmpty) {
                      return const Center(
                          child: Text(
                              "No attendance data"));
                    }

                    final students =
                    percentages.keys.toList();
                    final values =
                    percentages.values.toList();

                    final eligible =
                        values.where((v) => v >= 75).length;
                    final shortage =
                        values.where((v) => v < 75).length;

                    final average =
                        values.reduce((a, b) => a + b) /
                            values.length;

                    return SingleChildScrollView(
                      padding:
                      const EdgeInsets.all(16),
                      child: Column(
                        children: [

                          /// 🚨 Warning
                          if (shortage > 0)
                            Container(
                              width:
                              double.infinity,
                              padding:
                              const EdgeInsets
                                  .all(10),
                              margin:
                              const EdgeInsets
                                  .only(
                                  bottom:
                                  20),
                              decoration:
                              BoxDecoration(
                                color: Colors
                                    .red.shade100,
                                borderRadius:
                                BorderRadius
                                    .circular(
                                    10),
                              ),
                              child: Text(
                                "⚠️ $shortage Student(s) Below 75%",
                                style:
                                const TextStyle(
                                  color:
                                  Colors.red,
                                  fontWeight:
                                  FontWeight
                                      .bold,
                                ),
                              ),
                            ),

                          /// 📊 Class Average
                          Text(
                            "Class Average: ${average.toStringAsFixed(2)}%",
                            style:
                            const TextStyle(
                              fontSize: 16,
                              fontWeight:
                              FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 20),

                          /// 🥧 Pie Chart
                          SizedBox(
                            height: 250,
                            child: PieChart(
                              PieChartData(
                                sections: [
                                  PieChartSectionData(
                                    value:
                                    eligible.toDouble(),
                                    color:
                                    Colors.green,
                                    title:
                                    "Eligible\n$eligible",
                                  ),
                                  PieChartSectionData(
                                    value:
                                    shortage.toDouble(),
                                    color:
                                    Colors.red,
                                    title:
                                    "Shortage\n$shortage",
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 30),

                          /// 📊 Bar Chart
                          SizedBox(
                            height: 300,
                            child: BarChart(
                              BarChartData(
                                maxY: 100,
                                alignment:
                                BarChartAlignment
                                    .spaceAround,
                                barGroups:
                                List.generate(
                                  values.length,
                                      (index) =>
                                      BarChartGroupData(
                                        x: index,
                                        barRods: [
                                          BarChartRodData(
                                            toY:
                                            values[index],
                                            width: 22,
                                            color:
                                            values[index] >=
                                                75
                                                ? Colors
                                                .green
                                                : Colors
                                                .red,
                                          ),
                                        ],
                                      ),
                                ),
                                titlesData:
                                FlTitlesData(
                                  leftTitles:
                                  AxisTitles(
                                    sideTitles:
                                    SideTitles(
                                      showTitles:
                                      true,
                                    ),
                                  ),
                                  bottomTitles:
                                  AxisTitles(
                                    sideTitles:
                                    SideTitles(
                                      showTitles:
                                      true,
                                      getTitlesWidget:
                                          (value,
                                          meta) {
                                        int index =
                                        value
                                            .toInt();
                                        if (index <
                                            students
                                                .length) {
                                          String name =
                                          students[
                                          index];
                                          if (name
                                              .contains(
                                              '@')) {
                                            name = name
                                                .split(
                                                '@')
                                                .first;
                                          } else {
                                            name =
                                                name.substring(
                                                    0,
                                                    6);
                                          }
                                          return Text(
                                              name,
                                              style:
                                              const TextStyle(
                                                  fontSize:
                                                  10));
                                        }
                                        return const Text(
                                            "");
                                      },
                                    ),
                                  ),
                                  rightTitles:
                                  const AxisTitles(
                                    sideTitles:
                                    SideTitles(
                                        showTitles:
                                        false),
                                  ),
                                  topTitles:
                                  const AxisTitles(
                                    sideTitles:
                                    SideTitles(
                                        showTitles:
                                        false),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 30),

                          /// 📋 Detailed List
                          Column(
                            children: percentages
                                .entries
                                .map((entry) {
                              final isEligible =
                                  entry.value >= 75;

                              return Card(
                                child: ListTile(
                                  title:
                                  Text(entry.key),
                                  subtitle: Text(
                                      "Attendance: ${entry.value.toStringAsFixed(2)}%"),
                                  trailing: Text(
                                    isEligible
                                        ? "Eligible"
                                        : "Shortage",
                                    style:
                                    TextStyle(
                                      color:
                                      isEligible
                                          ? Colors
                                          .green
                                          : Colors
                                          .red,
                                      fontWeight:
                                      FontWeight
                                          .bold,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}