import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/models/history/history_item.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_month.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_record_row.dart';

/// The person's history by month, as a sliver (`PessoaHistorico`): each
/// month's header, then its records in one card; older months as collapsed
/// cards. [items] comes from `buildHistory`.
class HistoryList extends StatelessWidget {
  final List<HistoryItem> items;

  /// Today, for "Hoje" in the rows.
  final DateTime now;

  final ValueChanged<MonetaryRecord> onRecordTap;
  final ValueChanged<MonetaryRecord> onRecordLongPress;

  /// Expands a collapsed month, or collapses an expanded one.
  final ValueChanged<YearMonth> onMonthToggled;

  /// Space between two months.
  static const double _monthGap = OweMeSpacing.s20;

  const HistoryList({
    super.key,
    required this.items,
    required this.now,
    required this.onRecordTap,
    required this.onRecordLongPress,
    required this.onMonthToggled,
  });

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final topGap = index == 0 ? 0.0 : _monthGap;
        return switch (items[index]) {
          MonthHeader(:final summary, :final isCollapsible) => Padding(
            padding: EdgeInsets.only(top: topGap, bottom: OweMeSpacing.s8),
            child: HistoryMonthHeader(
              summary: summary,
              onCollapse: isCollapsible
                  ? () => onMonthToggled(summary.month)
                  : null,
            ),
          ),
          CollapsedMonth(:final summary) => Padding(
            padding: EdgeInsets.only(top: topGap),
            child: HistoryCollapsedMonth(
              summary: summary,
              onExpand: () => onMonthToggled(summary.month),
            ),
          ),
          RecordItem(:final record, :final recurrence) => _RecordInCard(
            isFirst: index == 0 || items[index - 1] is! RecordItem,
            isLast:
                index == items.length - 1 || items[index + 1] is! RecordItem,
            child: (inkRadius) => HistoryRecordRow(
              record: record,
              recurrence: recurrence,
              now: now,
              onTap: () => onRecordTap(record),
              onLongPress: () => onRecordLongPress(record),
              borderRadius: inkRadius,
            ),
          ),
        };
      },
    );
  }
}

/// A row's slice of its month's card. The list builds rows one at a time, so
/// each draws its part: the sides, plus the rounded top on the month's first
/// row and the rounded bottom on its last, with a divider between rows.
class _RecordInCard extends StatelessWidget {
  final bool isFirst;
  final bool isLast;

  /// Builds the row, given the corners its ink should round to.
  final Widget Function(BorderRadius inkRadius) child;

  const _RecordInCard({
    required this.isFirst,
    required this.isLast,
    required this.child,
  });

  static const Radius _outer = Radius.circular(OweMeRadii.list);

  // The row sits inside the card's 1 px border, so its ink rounds 1 px
  // tighter.
  static const Radius _inner = Radius.circular(OweMeRadii.list - 1);

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final side = BorderSide(color: neutral.fio);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: OweMeSpacing.screenMargin),
      decoration: BoxDecoration(
        color: neutral.superficie,
        border: Border(
          left: side,
          right: side,
          top: isFirst ? side : BorderSide.none,
          bottom: isLast ? side : BorderSide.none,
        ),
        borderRadius: BorderRadius.vertical(
          top: isFirst ? _outer : Radius.zero,
          bottom: isLast ? _outer : Radius.zero,
        ),
      ),
      // The ink of a pressed row draws on this, above the card's color.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isFirst) const Divider(indent: HistoryRecordRow.dividerIndent),
            child(
              BorderRadius.vertical(
                top: isFirst ? _inner : Radius.zero,
                bottom: isLast ? _inner : Radius.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
