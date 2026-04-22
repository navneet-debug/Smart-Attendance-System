# PDF Download Fix - Approved Plan
Status: In Progress

## Steps:
- [x] 1. Update pubspec.yaml - Add share_plus ^10.0.2
- [x] 2. Run `flutter pub get`
- [x] 3. Create lib/features/admin/utils/pdf_exporter.dart - Unified save/share
- [x] 4. Refactor export_attendance_mobile.dart - Use exporter
- [x] 5. Refactor export_all_attendance.dart - Use exporter  
- [x] 6. Refactor department_attendance_report.dart - Use exporter (silent mode)
- [x] 7. Update lib/features/admin/utils/export_attendance.dart - Export new utils
- [x] 8. Refactor attendance_list_screen.dart - Remove duplicate, use import
- [ ] 9. Minor fixes admin_dashboard.dart snackbars/context
- [ ] 10. Update all TODO*.md - Mark PDF fix complete
- [ ] 11. Test: flutter run on Android device/emulator, check Downloads/share

**Completed Steps Will Be Marked Here**

**Next:** pubspec update then pub get.
