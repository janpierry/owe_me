import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/models/home_summary.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_people_section.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_summary_card.dart';
import 'package:owe_me/src/presentation/widgets/shared/new_record_fab.dart';

/// The Home's content once people are loaded: the summary card, then the
/// people (`Main`).
class HomeBody extends StatelessWidget {
  final HomeSummary summary;
  final List<Debtor> people;
  final VoidCallback onAddPerson;
  final ValueChanged<Debtor> onPersonTap;

  /// See [HomePeopleSection.highlightedPersonId].
  final int? highlightedPersonId;

  const HomeBody({
    super.key,
    required this.summary,
    required this.people,
    required this.onAddPerson,
    required this.onPersonTap,
    this.highlightedPersonId,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.only(
        top: OweMeSpacing.s8,
        bottom: MediaQuery.paddingOf(context).bottom + NewRecordFab.clearance,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OweMeSpacing.screenMargin,
          ),
          child: HomeSummaryCard(summary: summary),
        ),
        const SizedBox(height: OweMeSpacing.s16),
        HomePeopleSection(
          people: people,
          onAddPerson: onAddPerson,
          onPersonTap: onPersonTap,
          highlightedPersonId: highlightedPersonId,
        ),
      ],
    );
  }
}
