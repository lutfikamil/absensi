import 'package:flutter_test/flutter_test.dart';
import 'package:lmdigital_absensi/absensi_page.dart';

void main() {
  test('attendance type distinguishes check-in and check-out', () {
    expect(AttendanceType.masuk, isNot(AttendanceType.pulang));
  });
}
