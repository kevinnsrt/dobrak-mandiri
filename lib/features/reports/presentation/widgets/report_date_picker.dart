import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/date_formatter.dart';
import 'package:dobrak_mandiri_app/data/models/sales_report.dart';
import 'package:flutter/material.dart';

/// Pemilih tanggal terlokalisasi bahasa Indonesia untuk Mingguan (Senin-Minggu) & Bulanan.
Future<DateTime?> pickReportDate(
  BuildContext context, {
  required ReportPeriod period,
  required DateTime initialDate,
}) {
  final now = DateTime.now();
  final safeInitial = initialDate.isAfter(now) ? now : initialDate;

  if (period == ReportPeriod.weekly) {
    return showDialog<DateTime>(
      context: context,
      builder: (_) => _WeekRangePickerDialog(
        initialDate: safeInitial,
        firstDate: DateTime(2020),
        lastDate: now,
      ),
    );
  }

  return showDatePicker(
    context: context,
    initialDate: safeInitial,
    firstDate: DateTime(2020),
    lastDate: now,
    helpText: period == ReportPeriod.monthly
        ? 'Pilih Bulan Laporan'
        : 'Pilih Tanggal Laporan',
    cancelText: 'Batal',
    confirmText: 'Pilih',
    fieldLabelText: 'Masukkan Tanggal',
    errorFormatText: 'Format tanggal tidak valid',
    errorInvalidText: 'Tanggal di luar rentang yang diperbolehkan',
  );
}

/// Pemilih rentang tanggal kustom terlokalisasi bahasa Indonesia.
Future<DateTimeRange?> pickCustomDateRange(
  BuildContext context, {
  required DateTimeRange initialRange,
}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final firstDate = DateTime(2020);

  var start = DateTime(
    initialRange.start.year,
    initialRange.start.month,
    initialRange.start.day,
  );
  var end = DateTime(
    initialRange.end.year,
    initialRange.end.month,
    initialRange.end.day,
  );
  if (start.isBefore(firstDate)) start = firstDate;
  if (end.isAfter(today)) end = today;
  if (start.isAfter(end)) start = end;

  return showDateRangePicker(
    context: context,
    firstDate: firstDate,
    lastDate: today,
    initialDateRange: DateTimeRange(start: start, end: end),
    helpText: 'Pilih Rentang Tanggal',
    cancelText: 'Batal',
    confirmText: 'Terapkan',
    saveText: 'Terapkan',
    fieldStartLabelText: 'Tanggal Mulai',
    fieldEndLabelText: 'Tanggal Akhir',
    errorFormatText: 'Format tanggal tidak valid',
    errorInvalidText: 'Tanggal di luar rentang yang diperbolehkan',
    errorInvalidRangeText: 'Rentang tanggal tidak valid',
  );
}

/// Menghitung hari Senin awal minggu kalender untuk suatu tanggal.
DateTime weekMondayOf(DateTime date) {
  final normalized = DateTime(date.year, date.month, date.day);
  return normalized.subtract(Duration(days: normalized.weekday - 1));
}

class _WeekRangePickerDialog extends StatefulWidget {
  const _WeekRangePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_WeekRangePickerDialog> createState() => _WeekRangePickerDialogState();
}

class _WeekRangePickerDialogState extends State<_WeekRangePickerDialog> {
  late DateTime _displayedMonth;
  late DateTime _selectedMonday;

  static const List<String> _weekdayHeaders = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  @override
  void initState() {
    super.initState();
    _selectedMonday = weekMondayOf(widget.initialDate);
    _displayedMonth = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
    );
  }

  DateTime get _latestAllowedMonday => weekMondayOf(widget.lastDate);
  DateTime get _earliestAllowedMonday => weekMondayOf(widget.firstDate);

  bool _isWeekSelectable(DateTime monday) {
    return !monday.isBefore(_earliestAllowedMonday) &&
        !monday.isAfter(_latestAllowedMonday);
  }

  void _changeMonth(int delta) {
    final next = DateTime(_displayedMonth.year, _displayedMonth.month + delta);
    final minMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    final maxMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    if (next.isBefore(minMonth) || next.isAfter(maxMonth)) return;
    setState(() {
      _displayedMonth = next;
    });
  }

  List<List<DateTime>> _buildMonthWeeks(DateTime month) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final lastOfMonth = DateTime(month.year, month.month + 1, 0);
    final startMonday = weekMondayOf(firstOfMonth);
    final endSunday = weekMondayOf(lastOfMonth).add(const Duration(days: 6));

    final weeks = <List<DateTime>>[];
    var cursor = startMonday;
    while (!cursor.isAfter(endSunday)) {
      weeks.add(
        List.generate(7, (i) => cursor.add(Duration(days: i))),
      );
      cursor = cursor.add(const Duration(days: 7));
    }
    return weeks;
  }

  @override
  Widget build(BuildContext context) {
    final selectedSunday = _selectedMonday.add(const Duration(days: 6));
    final weeks = _buildMonthWeeks(_displayedMonth);
    final minMonth = DateTime(widget.firstDate.year, widget.firstDate.month);
    final maxMonth = DateTime(widget.lastDate.year, widget.lastDate.month);
    final canGoPrev = _displayedMonth.isAfter(minMonth);
    final canGoNext = _displayedMonth.isBefore(maxMonth);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pilih Minggu Laporan',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.lightGreenBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Senin–Minggu: ${DateFormatter.formatDate(_selectedMonday)} - ${DateFormatter.formatDate(selectedSunday)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryGreen,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'Bulan Sebelumnya',
                    onPressed: canGoPrev ? () => _changeMonth(-1) : null,
                  ),
                  Flexible(
                    child: Text(
                      DateFormatter.formatMonthYear(_displayedMonth),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'Bulan Berikutnya',
                    onPressed: canGoNext ? () => _changeMonth(1) : null,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: _weekdayHeaders
                    .map(
                      (label) => Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              ...weeks.map((weekDays) {
                final monday = weekDays.first;
                final isSelectedWeek =
                    DateFormatter.isSameDay(monday, _selectedMonday);
                final selectable = _isWeekSelectable(monday);

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: selectable
                        ? () {
                            setState(() {
                              _selectedMonday = monday;
                            });
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelectedWeek
                            ? AppTheme.lightGreenBg
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: isSelectedWeek
                            ? Border.all(
                                color: AppTheme.primaryGreen,
                                width: 1.5,
                              )
                            : null,
                      ),
                      child: Row(
                        children: weekDays.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final day = entry.value;
                          final inDisplayedMonth =
                              day.month == _displayedMonth.month;
                          final isEndpoint = idx == 0 || idx == 6;

                          return Expanded(
                            child: Center(
                              child: Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelectedWeek && isEndpoint
                                      ? AppTheme.primaryGreen
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${day.day}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelectedWeek
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: !selectable
                                        ? Colors.grey.shade400
                                        : isSelectedWeek && isEndpoint
                                            ? Colors.white
                                            : isSelectedWeek
                                                ? AppTheme.darkGreen
                                                : inDisplayedMonth
                                                    ? Colors.black87
                                                    : Colors.grey.shade500,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _selectedMonday),
          child: const Text('Pilih'),
        ),
      ],
    );
  }
}
