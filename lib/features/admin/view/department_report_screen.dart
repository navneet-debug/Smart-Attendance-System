import 'package:flutter/material.dart';
import 'package:attendance_app/features/admin/utils/department_attendance_report.dart';

class DepartmentReportScreen extends StatelessWidget {
  const DepartmentReportScreen({Key? key}) : super(key: key);

  Future<void> _generateReport(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Generating department report...')),
    );
    try {
      await generateDepartmentReport();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('CSE TE-A Report PDF exported and shared!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Report generation failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Department Report')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.analytics_outlined, size: 80, color: Colors.blue),
              SizedBox(height: 16),
              Text(
                'CSE TE-A Attendance Monitoring Report',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Generate comprehensive department-level report with real data',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _generateReport(context),
        icon: const Icon(Icons.picture_as_pdf),
        label: const Text('Generate Report'),
        backgroundColor: Colors.blue,
      ),
    );
  }
}
