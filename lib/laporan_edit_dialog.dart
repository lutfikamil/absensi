import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AttendanceEditDialog extends StatefulWidget {
  final String attendanceId;
  final Map<String, dynamic> data;

  const AttendanceEditDialog({
    super.key,
    required this.attendanceId,
    required this.data,
  });

  @override
  State<AttendanceEditDialog> createState() => _AttendanceEditDialogState();
}

class _AttendanceEditDialogState extends State<AttendanceEditDialog> {
  late String _status;
  late final TextEditingController _jamMasukController;
  late final TextEditingController _jamPulangController;
  bool _saving = false;

  static final List<String> _allowedStatuses = ['hadir', 'absen', 'alpha'];

  @override
  void initState() {
    super.initState();
    final jamMasuk = (widget.data['jamMasuk'] as Timestamp?)?.toDate();
    final jamPulang = (widget.data['jamPulang'] as Timestamp?)?.toDate();

    _status = (widget.data['status'] ?? 'hadir').toString();
    _jamMasukController = TextEditingController(
      text: jamMasuk == null ? '' : DateFormat('HH:mm').format(jamMasuk),
    );
    _jamPulangController = TextEditingController(
      text: jamPulang == null ? '' : DateFormat('HH:mm').format(jamPulang),
    );

    if (!_allowedStatuses.contains(_status.toLowerCase())) {
      _status = 'hadir';
    }
  }

  DateTime _parseTime(String rawTime, DateTime fallbackDate) {
    final text = rawTime.trim();
    if (text.isEmpty) {
      return fallbackDate;
    }

    final parts = text.split(':');
    if (parts.length != 2) {
      throw FormatException('Format jam tidak valid. Gunakan HH:mm.');
    }

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      throw FormatException('Format jam tidak valid. Gunakan HH:mm.');
    }

    return DateTime(
      fallbackDate.year,
      fallbackDate.month,
      fallbackDate.day,
      hour.clamp(0, 23),
      minute.clamp(0, 59),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    try {
      final tanggal =
          (widget.data['tanggal'] as Timestamp?)?.toDate() ?? DateTime.now();
      final payload = <String, dynamic>{
        'status': _status.toLowerCase(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final jamMasukText = _jamMasukController.text.trim();
      final jamPulangText = _jamPulangController.text.trim();

      if (jamMasukText.isEmpty) {
        payload['jamMasuk'] = null;
      } else {
        payload['jamMasuk'] = Timestamp.fromDate(
          _parseTime(jamMasukText, tanggal),
        );
      }

      if (jamPulangText.isEmpty) {
        payload['jamPulang'] = null;
      } else {
        payload['jamPulang'] = Timestamp.fromDate(
          _parseTime(jamPulangText, tanggal),
        );
      }

      await FirebaseFirestore.instance
          .collection('absensi')
          .doc(widget.attendanceId)
          .update(payload);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Absensi berhasil dikoreksi.')),
        );
      }
    } on FormatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e, st) {
      debugPrint('Gagal menyimpan koreksi absensi: $e');
      debugPrintStack(stackTrace: st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan koreksi absensi.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  void dispose() {
    _jamMasukController.dispose();
    _jamPulangController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Koreksi Absensi'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Status'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _allowedStatuses.contains(_status.toLowerCase())
                  ? _status.toLowerCase()
                  : 'hadir',
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
              items: _allowedStatuses
                  .map(
                    (value) => DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _status = value);
                }
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _jamMasukController,
              decoration: const InputDecoration(
                labelText: 'Jam masuk (HH:mm)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _jamPulangController,
              decoration: const InputDecoration(
                labelText: 'Jam pulang (HH:mm)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
