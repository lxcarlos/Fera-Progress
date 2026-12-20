import 'package:flutter/material.dart';
import '../constants/categories.dart';
import '../database/db_helper.dart';
import '../models/habit.dart';
import '../utils/app_events.dart';

enum _ConsistencyPeriod { today, week, month, year }

class HabitConsistencyScreen extends StatefulWidget {
  const HabitConsistencyScreen({super.key});

  @override
  State<HabitConsistencyScreen> createState() => _HabitConsistencyScreenState();
}

class _HabitConsistencyScreenState extends State<HabitConsistencyScreen> {
  static const _monthNames = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  static const _shortMonthNames = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  final DBHelper _dbHelper = DBHelper();
  _ConsistencyPeriod _period = _ConsistencyPeriod.year;
  DateTime _anchorDate = DateTime.now();
  List<Habit> _habits = [];
  Map<int, Set<String>> _completedDates = {};
  bool _isLoading = true;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    AppEvents.tick.addListener(_onDataChanged);
    _loadData();
  }

  @override
  void dispose() {
    AppEvents.tick.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) _loadData();
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  _DateRange _rangeFor(_ConsistencyPeriod period, DateTime anchor) {
    switch (period) {
      case _ConsistencyPeriod.today:
        final day = _dateOnly(anchor);
        return _DateRange(day, day);
      case _ConsistencyPeriod.week:
        final start = _dateOnly(
          anchor,
        ).subtract(Duration(days: anchor.weekday - 1));
        return _DateRange(start, start.add(const Duration(days: 6)));
      case _ConsistencyPeriod.month:
        return _DateRange(
          DateTime(anchor.year, anchor.month),
          DateTime(anchor.year, anchor.month + 1, 0),
        );
      case _ConsistencyPeriod.year:
        final currentWeekStart = _dateOnly(
          anchor,
        ).subtract(Duration(days: anchor.weekday - 1));
        final end = currentWeekStart.add(const Duration(days: 6));
        final start = currentWeekStart.subtract(const Duration(days: 52 * 7));
        return _DateRange(start, end);
    }
  }

  Future<void> _loadData({bool showLoading = false}) async {
    final request = ++_loadGeneration;
    if (showLoading && mounted) setState(() => _isLoading = true);

    final range = _rangeFor(_period, _anchorDate);
    final habits = await _dbHelper.getAllHabits();
    final completedDates = await _dbHelper.getCompletedDatesByHabit(
      range.start,
      range.end,
    );
    if (!mounted || request != _loadGeneration) return;

    setState(() {
      _habits = habits
          .where((habit) => !habit.isTask && !habit.isPaused)
          .toList();
      _completedDates = completedDates;
      _isLoading = false;
    });
  }

  void _selectPeriod(_ConsistencyPeriod period) {
    if (_period == period && period != _ConsistencyPeriod.today) return;
    setState(() {
      _period = period;
      if (period == _ConsistencyPeriod.today) _anchorDate = DateTime.now();
    });
    _loadData(showLoading: true);
  }

  void _movePeriod(int offset) {
    setState(() {
      switch (_period) {
        case _ConsistencyPeriod.today:
          break;
        case _ConsistencyPeriod.week:
          _anchorDate = _anchorDate.add(Duration(days: offset * 7));
          break;
        case _ConsistencyPeriod.month:
          _anchorDate = DateTime(
            _anchorDate.year,
            _anchorDate.month + offset,
            1,
          );
          break;
        case _ConsistencyPeriod.year:
          _anchorDate = _anchorDate.add(Duration(days: offset * 52 * 7));
          break;
      }
    });
    _loadData(showLoading: true);
  }

  String _periodTitle(_DateRange range) {
    switch (_period) {
      case _ConsistencyPeriod.today:
        return 'Hoy · ${range.start.day} ${_shortMonthNames[range.start.month - 1]} ${range.start.year}';
      case _ConsistencyPeriod.week:
        return '${range.start.day} ${_shortMonthNames[range.start.month - 1]} – '
            '${range.end.day} ${_shortMonthNames[range.end.month - 1]} ${range.end.year}';
      case _ConsistencyPeriod.month:
        final month = _monthNames[_anchorDate.month - 1];
        return '${month[0].toUpperCase()}${month.substring(1)} ${_anchorDate.year}';
      case _ConsistencyPeriod.year:
        return '53 semanas · ${range.end.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final range = _rangeFor(_period, _anchorDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Constancia de hábitos',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  SegmentedButton<_ConsistencyPeriod>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: _ConsistencyPeriod.today,
                        label: Text('Hoy'),
                      ),
                      ButtonSegment(
                        value: _ConsistencyPeriod.week,
                        label: Text('Semana'),
                      ),
                      ButtonSegment(
                        value: _ConsistencyPeriod.month,
                        label: Text('Mes'),
                      ),
                      ButtonSegment(
                        value: _ConsistencyPeriod.year,
                        label: Text('Año'),
                      ),
                    ],
                    selected: {_period},
                    onSelectionChanged: (selection) =>
                        _selectPeriod(selection.first),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Período anterior',
                        onPressed: _period == _ConsistencyPeriod.today
                            ? null
                            : () => _movePeriod(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            _periodTitle(range),
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Período siguiente',
                        onPressed: _period == _ConsistencyPeriod.today
                            ? null
                            : () => _movePeriod(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildCategoryList(theme, range),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryList(ThemeData theme, _DateRange range) {
    final grouped = <String, List<Habit>>{
      for (final key in kCategories.keys) key: [],
    };
    for (final habit in _habits) {
      final category = grouped.containsKey(habit.category)
          ? habit.category
          : 'general';
      grouped[category]!.add(habit);
    }

    final categories = kCategories.entries
        .where((entry) => grouped[entry.key]!.isNotEmpty)
        .toList();
    if (categories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Crea un hábito en Hábitos para ver aquí su constancia.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: categories.map((entry) {
        final category = entry.value;
        final color = category['color'] as Color;
        final habits = grouped[entry.key]!;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark
                ? Colors.white.withValues(alpha: 0.045)
                : Colors.black.withValues(alpha: 0.025),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.38)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(category['icon'] as IconData, size: 19, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      category['label'] as String,
                      style: TextStyle(
                        color: color,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${habits.length} ${habits.length == 1 ? 'hábito' : 'hábitos'}',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.55,
                      ),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              if (habits.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 4),
                  child: Text(
                    'Sin hábitos activos en esta categoría',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.45,
                      ),
                      fontSize: 12,
                    ),
                  ),
                )
              else ...[
                const SizedBox(height: 10),
                for (var index = 0; index < habits.length; index++) ...[
                  if (index > 0)
                    Divider(
                      height: 18,
                      color: theme.dividerColor.withValues(alpha: 0.25),
                    ),
                  _buildHabitHeatmap(theme, habits[index], color, range),
                ],
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHabitHeatmap(
    ThemeData theme,
    Habit habit,
    Color categoryColor,
    _DateRange range,
  ) {
    final completedDates = _completedDates[habit.id] ?? const <String>{};
    final today = _dateOnly(DateTime.now());
    final createdAt = _dateOnly(habit.createdAt);
    var possibleDays = 0;
    var completedCount = 0;

    for (
      var day = range.start;
      !day.isAfter(range.end) && !day.isAfter(today);
      day = day.add(const Duration(days: 1))
    ) {
      if (day.isBefore(createdAt)) continue;
      possibleDays++;
      if (completedDates.contains(_dateKey(day))) completedCount++;
    }

    final percentage = possibleDays == 0
        ? null
        : (completedCount * 100 / possibleDays).round();
    final description = habit.description?.trim();
    final title = description == null || description.isEmpty
        ? habit.name
        : '${habit.name} · $description';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              percentage == null ? '—' : '$percentage%',
              style: TextStyle(
                color: categoryColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        _buildHeatmapCells(
          theme,
          habit,
          categoryColor,
          range,
          today,
          createdAt,
        ),
      ],
    );
  }

  Widget _buildHeatmapCells(
    ThemeData theme,
    Habit habit,
    Color categoryColor,
    _DateRange range,
    DateTime today,
    DateTime createdAt,
  ) {
    if (_period == _ConsistencyPeriod.today) {
      return LayoutBuilder(
        builder: (context, constraints) {
          const gap = 2.0;
          final cellSize = ((constraints.maxWidth - gap * 6) / 7)
              .clamp(0.0, 40.0)
              .toDouble();

          return Align(
            alignment: Alignment.centerLeft,
            child: SizedBox.square(
              dimension: cellSize,
              child: _buildCalendarCell(
                theme,
                range.start,
                categoryColor,
                _completedDates[habit.id] ?? const <String>{},
                today,
                createdAt,
              ),
            ),
          );
        },
      );
    }

    if (_period == _ConsistencyPeriod.year) {
      final leadingDays = range.start.weekday - 1;
      final totalDays = range.end.difference(range.start).inDays + 1;
      final weekCount = ((leadingDays + totalDays + 6) ~/ 7);
      final completedDates = _completedDates[habit.id] ?? const <String>{};

      return LayoutBuilder(
        builder: (context, constraints) {
          const weekGap = 1.0;
          const dayGap = 1.0;
          final weekWidth =
              (constraints.maxWidth - weekGap * (weekCount - 1)) / weekCount;
          final cellSize = weekWidth.clamp(1.0, 11.0).toDouble();

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(weekCount, (week) {
              final weekStart = range.start.add(Duration(days: week * 7));
              final showMonth = week == 0 || weekStart.day <= 7;
              return Padding(
                padding: EdgeInsets.only(
                  right: week == weekCount - 1 ? 0 : weekGap,
                ),
                child: SizedBox(
                  width: weekWidth,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 12,
                        child: showMonth
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: OverflowBox(
                                  alignment: Alignment.centerLeft,
                                  minWidth: 0,
                                  maxWidth: 28,
                                  child: Text(
                                    _shortMonthNames[weekStart.month - 1],
                                    style: TextStyle(
                                      fontSize: 7,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                ),
                              )
                            : null,
                      ),
                      ...List.generate(7, (weekday) {
                        final date = weekStart.add(Duration(days: weekday));
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: weekday == 6 ? 0 : dayGap,
                          ),
                          child: Center(
                            child: _buildDateCell(
                              theme,
                              date,
                              categoryColor,
                              completedDates,
                              today,
                              createdAt,
                              cellSize,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            }),
          );
        },
      );
    }

    final leadingDays = _period == _ConsistencyPeriod.month
        ? range.start.weekday - 1
        : 0;
    final dayCount = range.end.difference(range.start).inDays + 1;
    final cells = <DateTime?>[
      ...List<DateTime?>.filled(leadingDays, null),
      for (var i = 0; i < dayCount; i++) range.start.add(Duration(days: i)),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final completedDates = _completedDates[habit.id] ?? const <String>{};

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 2.0;
        final cellSize = ((constraints.maxWidth - gap * 6) / 7)
            .clamp(0.0, 40.0)
            .toDouble();

        return Column(
          children: [
            Row(
              children: List.generate(7, (column) {
                return Padding(
                  padding: EdgeInsets.only(right: column == 6 ? 0 : gap),
                  child: SizedBox(
                    width: cellSize,
                    height: 16,
                    child: Center(
                      child: Text(
                        const ['L', 'M', 'X', 'J', 'V', 'S', 'D'][column],
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.5,
                          ),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 3),
            for (var row = 0; row < cells.length ~/ 7; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: gap),
                child: Row(
                  children: List.generate(7, (column) {
                    final date = cells[row * 7 + column];
                    return Padding(
                      padding: EdgeInsets.only(right: column == 6 ? 0 : gap),
                      child: SizedBox.square(
                        dimension: cellSize,
                        child: date == null
                            ? _buildEmptyCalendarCell(theme)
                            : _buildCalendarCell(
                                theme,
                                date,
                                categoryColor,
                                completedDates,
                                today,
                                createdAt,
                              ),
                      ),
                    );
                  }),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyCalendarCell(ThemeData theme) {
    final neutral = theme.brightness == Brightness.dark
        ? const Color(0xFF2A2D31)
        : const Color(0xFFE2E8F0);

    return Container(
      decoration: BoxDecoration(
        color: neutral.withValues(alpha: 0.35),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }

  Widget _buildCalendarCell(
    ThemeData theme,
    DateTime date,
    Color categoryColor,
    Set<String> completedDates,
    DateTime today,
    DateTime createdAt,
  ) {
    final isEligible = !date.isBefore(createdAt) && !date.isAfter(today);
    final isCompleted = isEligible && completedDates.contains(_dateKey(date));
    final isToday = isEligible && isSameDay(date, today);
    final neutral = theme.brightness == Brightness.dark
        ? const Color(0xFF2A2D31)
        : const Color(0xFFE2E8F0);
    final fill = isCompleted
        ? categoryColor
        : isEligible
        ? neutral
        : neutral.withValues(alpha: 0.45);
    final textColor = isCompleted
        ? Colors.black87
        : theme.colorScheme.onSurface.withValues(
            alpha: isEligible ? 0.85 : 0.4,
          );
    final dateLabel = '${date.day}/${date.month}/${date.year}';

    return Tooltip(
      message:
          '$dateLabel · ${isCompleted
              ? 'Completado'
              : isEligible
              ? 'Pendiente'
              : 'Sin registro'}',
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(
            color: isToday
                ? categoryColor
                : theme.dividerColor.withValues(alpha: 0.28),
            width: isToday ? 2 : 0.7,
          ),
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            color: textColor,
            fontSize: 11,
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildDateCell(
    ThemeData theme,
    DateTime date,
    Color categoryColor,
    Set<String> completedDates,
    DateTime today,
    DateTime createdAt,
    double size,
  ) {
    final isEligible = !date.isBefore(createdAt) && !date.isAfter(today);
    final isCompleted = isEligible && completedDates.contains(_dateKey(date));
    final neutral = theme.brightness == Brightness.dark
        ? const Color(0xFF2A2D31)
        : const Color(0xFFE2E8F0);
    final fill = isCompleted ? categoryColor : neutral;
    final dateLabel = '${date.day}/${date.month}/${date.year}';

    return Tooltip(
      message:
          '$dateLabel · ${isCompleted
              ? 'Completado'
              : isEligible
              ? 'Pendiente'
              : 'Sin registro'}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(size * 0.23),
          border: isEligible && isSameDay(date, today)
              ? Border.all(color: categoryColor, width: size < 8 ? 0.7 : 1.2)
              : null,
        ),
      ),
    );
  }

  bool isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

class _DateRange {
  final DateTime start;
  final DateTime end;

  const _DateRange(this.start, this.end);
}
