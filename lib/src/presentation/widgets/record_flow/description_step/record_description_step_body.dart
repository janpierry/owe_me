import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/validation_mappers/description_validation_mapper.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/description_step/record_description_field.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/description_step/record_favorite_chips.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_field_error.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_summary_line.dart';
import 'package:owe_me/src/presentation/widgets/shared/dashed_outline_painter.dart';

/// The record flow's second step, top to bottom: the summary of the first
/// step, the description with its star, and the favorites, which fill the
/// rest of the screen and scroll (`AnotarDescricao` and its variations).
///
/// While editing the favorites, the field hides and the chips can be
/// removed (`AnotarDescricaoEditar`).
class RecordDescriptionStepBody extends StatelessWidget {
  static const _sideMargin = EdgeInsets.symmetric(
    horizontal: OweMeSpacing.screenMargin,
  );

  final RecordDescriptionStepState state;
  final TextEditingController descriptionController;
  final FocusNode descriptionFocusNode;

  const RecordDescriptionStepBody({
    super.key,
    required this.state,
    required this.descriptionController,
    required this.descriptionFocusNode,
  });

  @override
  Widget build(BuildContext context) {
    final setup = state.setup;
    final amount = setup.draft.amount;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (amount != null) ...[
            Padding(
              padding: _sideMargin,
              child: RecordSummaryLine(
                nickname: setup.debtor.nickname,
                kind: state.kind,
                amount: amount,
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (!state.isEditingFavorites) ...[
            _DescriptionSection(
              state: state,
              controller: descriptionController,
              focusNode: descriptionFocusNode,
            ),
            const SizedBox(height: 20),
          ],
          Padding(
            padding: _sideMargin,
            child: _FavoritesSection(state: state),
          ),
        ],
      ),
    );
  }
}

/// "Descrição (opcional)", the field and, past the length limit, its error.
/// The label turns red with the error, as in the first step.
class _DescriptionSection extends StatelessWidget {
  final RecordDescriptionStepState state;
  final TextEditingController controller;
  final FocusNode focusNode;

  const _DescriptionSection({
    required this.state,
    required this.controller,
    required this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RecordDescriptionStepBloc>();
    final description = state.description;
    final error = description.showError ? description.failure?.uiMessage : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: RecordDescriptionStepBody._sideMargin,
          child: Text(
            'Descrição (opcional)',
            style: OweMeTextStyles.rotulo.copyWith(
              fontWeight: FontWeight.w600,
              color: error != null
                  ? Theme.of(context).colorScheme.error
                  : context.neutralColors.tinta2,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          // The star's 48 px button reaches 8 px into the right margin, so
          // the star itself lines up with the content (`AnotarDescricao`).
          padding: const EdgeInsetsDirectional.only(
            start: OweMeSpacing.screenMargin,
            end: OweMeSpacing.screenMargin - 8,
          ),
          child: RecordDescriptionField(
            controller: controller,
            hasError: error != null,
            focusNode: focusNode,
            isFavorite: state.isFavorite,
            onChanged: (text) => bloc.add(
              RecordDescriptionStepDescriptionChanged(description: text),
            ),
            onSubmitted: () =>
                bloc.add(const RecordDescriptionStepContinueRequested()),
            onStarPressed: state.isStarEnabled
                ? () => bloc.add(const RecordDescriptionStepStarPressed())
                : null,
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: RecordDescriptionStepBody._sideMargin,
            child: RecordFieldError(message: error),
          ),
        ],
      ],
    );
  }
}

/// The favorites' header and chips, in whichever form the state calls for:
/// all of them, the ones matching the typed text, the ones being edited, or
/// the explanation when there are none.
class _FavoritesSection extends StatelessWidget {
  static const _hint =
      'Para guardar uma descrição nova, escreva acima e toque na estrela.';
  static const _editingNote =
      'Toque no ✕ para tirar das favoritas. As anotações antigas não mudam.';

  final RecordDescriptionStepState state;

  const _FavoritesSection({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RecordDescriptionStepBloc>();

    switch (state.favoritesStatus) {
      case FormStatus.loading || FormStatus.initial:
        return const SizedBox.shrink();
      case FormStatus.error:
        return const RecordFieldError(
          message: 'Não foi possível carregar as favoritas.',
        );
      case FormStatus.success:
        break;
    }

    final favorites = state.visibleFavorites;
    final chips = RecordFavoriteChips(
      favorites: favorites,
      isSelected: state.isSelected,
      onSelected: (favorite) =>
          bloc.add(RecordDescriptionStepFavoriteSelected(favorite: favorite)),
      onRemoved: state.isEditingFavorites
          ? (favorite) => bloc.add(
              RecordDescriptionStepFavoriteRemoved(favorite: favorite),
            )
          : null,
    );

    if (state.isEditingFavorites) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FavoritesHeader(
            title: 'Editando favoritas · ${favorites.length}',
            action: TextButton(
              onPressed: () => bloc.add(
                const RecordDescriptionStepEditingChanged(isEditing: false),
              ),
              style: _FavoritesHeader.actionStyle,
              child: const Text('Concluir'),
            ),
          ),
          const SizedBox(height: 4),
          _Note(_editingNote),
          const SizedBox(height: 20),
          chips,
        ],
      );
    }

    if (state.favorites.isEmpty) return const _EmptyFavorites();

    if (state.isFiltering) {
      // No match: just the typed text and "Continuar".
      if (favorites.isEmpty) return const SizedBox.shrink();
      final count = favorites.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FavoritesHeader(
            title: count == 1
                ? '1 favorita com “${state.query}”'
                : '$count favoritas com “${state.query}”',
          ),
          const SizedBox(height: 4),
          chips,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FavoritesHeader(
          title: 'Favoritas · ${favorites.length}',
          action: TextButton(
            onPressed: () => bloc.add(
              const RecordDescriptionStepEditingChanged(isEditing: true),
            ),
            style: _FavoritesHeader.actionStyle,
            child: const Text('Editar'),
          ),
        ),
        const SizedBox(height: 4),
        chips,
        const SizedBox(height: 20),
        _Note(_hint),
      ],
    );
  }
}

/// The favorites' title, "Mais usadas primeiro" under it and, on the right,
/// "Editar" or "Concluir".
class _FavoritesHeader extends StatelessWidget {
  static final actionStyle = TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    textStyle: OweMeTextStyles.botao.copyWith(fontSize: 15),
  );

  final String title;
  final Widget? action;

  const _FavoritesHeader({required this.title, this.action});

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final action = this.action;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: OweMeTextStyles.corpo.copyWith(
                      fontWeight: FontWeight.w600,
                      color: neutral.tinta,
                    ),
                  ),
                ),
                Text(
                  'Mais usadas primeiro',
                  style: OweMeTextStyles.legenda.copyWith(
                    color: neutral.tinta2,
                  ),
                ),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 8), action],
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;

  const _Note(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: OweMeTextStyles.secundario.copyWith(
        color: context.neutralColors.tinta2,
      ),
    );
  }
}

/// With no favorites yet, what they are and how one is made
/// (`AnotarDescricaoVazia`).
class _EmptyFavorites extends StatelessWidget {
  const _EmptyFavorites();

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    return CustomPaint(
      foregroundPainter: DashedOutlinePainter(
        color: neutral.contornoSuave,
        radius: OweMeRadii.list,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: neutral.superficie2,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.star_border, size: 26, color: neutral.tinta2),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Nenhuma favorita ainda',
              textAlign: TextAlign.center,
              style: OweMeTextStyles.corpo.copyWith(
                fontWeight: FontWeight.w600,
                color: neutral.tinta,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Escreva a descrição acima e toque na estrela ao lado do campo. '
              'Da próxima vez ela aparece aqui, pronta para um toque.',
              textAlign: TextAlign.center,
              style: OweMeTextStyles.rotulo.copyWith(
                fontWeight: FontWeight.w400,
                color: neutral.tinta2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
