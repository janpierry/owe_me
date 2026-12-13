import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_person_row.dart';

/// The "Pessoas" title, with the button that adds a person, over the list of
/// people.
class HomePeopleSection extends StatelessWidget {
  final List<Debtor> people;
  final VoidCallback onAddPerson;
  final ValueChanged<Debtor> onPersonTap;

  /// The person whose row is tinted, if any: see [HomePersonRow.highlighted].
  final int? highlightedPersonId;

  const HomePeopleSection({
    super.key,
    required this.people,
    required this.onAddPerson,
    required this.onPersonTap,
    this.highlightedPersonId,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          // The button's 48 px target ends 8 px from the edge, so its 24 px
          // icon lines up with the cards below.
          padding: const EdgeInsetsDirectional.only(
            start: OweMeSpacing.screenMargin,
            end: OweMeSpacing.s8,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: OweMeSizes.minTouchTarget,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Pessoas',
                      style: OweMeTextStyles.tituloSecao.copyWith(
                        color: neutral.tinta,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onAddPerson,
                  tooltip: 'Adicionar pessoa',
                  color: context.accentColors.acentoTexto,
                  icon: const Icon(Icons.person_add_alt),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OweMeSpacing.screenMargin,
          ),
          // A plain column, not a lazy list: a personal notebook holds a few
          // dozen people at most, and the card has to wrap them all.
          child: Material(
            color: neutral.superficie,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: OweMeRadii.listBorder,
              side: BorderSide(color: neutral.fio),
            ),
            child: Column(
              children: [
                for (final (index, person) in people.indexed) ...[
                  if (index > 0) Divider(indent: HomePersonRow.dividerIndent),
                  HomePersonRow(
                    // A row keeps its tint when the list reorders.
                    key: ValueKey(person.id),
                    person: person,
                    onTap: () => onPersonTap(person),
                    highlighted:
                        highlightedPersonId != null &&
                        person.id == highlightedPersonId,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
