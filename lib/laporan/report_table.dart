import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ReportTable extends StatelessWidget {
  final List<String> headers;
  final List<List<dynamic>> rows;
  final List<String> actionIds;
  final void Function(String)? onEdit;

  const ReportTable({
    super.key,
    required this.headers,
    required this.rows,
    this.actionIds = const [],
    this.onEdit,
  });

  DataCell _buildEditActionButton(String attendanceId) {
    if (attendanceId.isEmpty) return const DataCell(Text('-'));
    return DataCell(
      TextButton.icon(
        onPressed: onEdit == null ? null : () => onEdit!(attendanceId),
        icon: const Icon(Icons.edit_calendar_outlined, size: 16),
        label: const Text('Koreksi'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasActions = actionIds.isNotEmpty;
    final displayHeaders = hasActions ? [...headers, 'Aksi'] : headers;
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: MediaQuery.of(context).size.width - 64,
          ),
          child: DataTable(
            headingRowColor: WidgetStateProperty.resolveWith(
              (states) => Colors.blueGrey.shade50,
            ),
            dataRowMinHeight: 42,
            dataRowMaxHeight: 52,
            columnSpacing: 18,
            horizontalMargin: 12,
            columns: displayHeaders
                .map((header) => DataColumn(label: Text(header)))
                .toList(),
            rows: rows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value;

              final cells = row.asMap().entries.map((entry) {
                final idx = entry.key;
                final value = entry.value;
                final header = headers.length > idx ? headers[idx] : '';

                if ((header == 'Gaji' || header == 'Total Gaji') &&
                    (value is num)) {
                  return DataCell(Text(formatter.format(value)));
                }

                return DataCell(
                  Text(
                    value is DateTime
                        ? DateFormat('dd MMM yyyy', 'id_ID').format(value)
                        : value.toString(),
                  ),
                );
              }).toList();

              if (hasActions) {
                final aid = actionIds.length > index ? actionIds[index] : '';
                cells.add(_buildEditActionButton(aid));
              }

              return DataRow(
                color: WidgetStateProperty.resolveWith((states) {
                  if (index.isEven) return Colors.white;
                  return Colors.grey.shade50;
                }),
                cells: cells,
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
