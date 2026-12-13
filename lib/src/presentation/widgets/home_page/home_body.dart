import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/models/home_summary.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_people_section.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_summary_card.dart';

/// The Home's content once people are loaded: the summary card, then the
/// people (`Main`).
class HomeBody extends StatelessWidget {
  final HomeSummary summary;
  final List<Debtor> people;
  final VoidCallback onAddPerson;
  final ValueChanged<Debtor> onPersonTap;

  /// Room under the last row, so the "Anotar" button never covers it when
  /// the list is scrolled to the end: the button, its 16 px margin and 16 px
  /// of air between them.
  static const double fabClearance = OweMeSizes.fab + 2 * OweMeSpacing.s16;

  const HomeBody({
    super.key,
    required this.summary,
    required this.people,
    required this.onAddPerson,
    required this.onPersonTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.only(
        top: OweMeSpacing.s8,
        bottom: MediaQuery.paddingOf(context).bottom + fabClearance,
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
        ),
      ],
    );
  }
}
