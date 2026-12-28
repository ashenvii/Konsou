import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/links.dart';
import '../../app/support_actions.dart';
import '../../components/cap_centered.dart';
import '../../components/flat_key.dart';
import '../../components/kofi_logo.dart';
import '../../components/pressable.dart';
import '../../components/solid_key.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../icons/score_star.dart';
import 'nekomimi_stage.dart';

/// The key to Ko-fi with the small Nekomimi hanging on it. Whoever places it
/// keeps the room over it that he needs.
class DonateKey extends StatelessWidget {
  const DonateKey({
    super.key,
    required this.onPressed,
    this.height = Tokens.supportKeyHeight,
    this.logoHeight = Tokens.supportLogo,
  });

  final VoidCallback onPressed;
  final double height;
  final double logoHeight;

  @override
  Widget build(BuildContext context) => NekomimiOnKey(
    builder: (context, tapped) => Pressable(
      label: 'Donate on Ko-fi',
      onPressed: onPressed,
      focusColor: Tokens.onPop,
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: Tokens.keyCorners,
          boxShadow: [
            BoxShadow(
              color: Tokens.popFill.withValues(alpha: 0.33),
              blurRadius: Tokens.shadowBlur,
              offset: const Offset(0, Tokens.shadowDrop),
            ),
          ],
        ),
        child: FlatKey(
          words: true,
          main: true,
          lit: state.hovered,
          sunk: state.pressed || tapped,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: double.infinity,
              minHeight: height,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Tokens.space3,
                vertical: Tokens.space2,
              ),
              child: Center(
                heightFactor: 1,
                // the logo keeps its shape and its words, so a large text
                // makes both a little smaller where the key is narrow
                child: FittedBox(fit: BoxFit.scaleDown, child: _face()),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _face() {
    final style = AppText.label(Tokens.onPop, bold: true);
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CapCentered(
            style: style,
            child: Text('Donate on', style: style),
          ),
          const SizedBox(width: Tokens.space2),
          KofiLogo(height: logoHeight),
        ],
      ),
    );
  }
}

/// Where the donate key goes, written out. It is not a key itself.
class DonateAddress extends StatelessWidget {
  const DonateAddress({
    super.key,
    this.size = Tokens.supportText,
    this.align = TextAlign.center,
  });

  final double size;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.35,
    child: Text(
      Links.formatAddress(Links.kofi),
      textAlign: align,
      style: AppText.label(Tokens.onPop, bold: true, size: size).wrapped,
    ),
  );
}

/// The [DonateKey] as wide as its place, its address and what a donation is
/// under it. The last line grows to [noteScale] at most.
class DonateBlock extends StatelessWidget {
  const DonateBlock({
    super.key,
    required this.onPressed,
    this.noteScale = double.infinity,
  });

  final VoidCallback onPressed;
  final double noteScale;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DonateKey(onPressed: onPressed),
      const SizedBox(height: Tokens.space2),
      const DonateAddress(),
      const SizedBox(height: Tokens.space1),
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: noteScale,
        child: StageLeaves(
          child: Text(
            'A once-off donation, any amount.',
            textAlign: TextAlign.center,
            style: AppText.label(
              Tokens.supportInkSoft,
              size: Tokens.supportNote,
            ).wrapped,
          ),
        ),
      ),
    ],
  );
}

/// The two ways to help without paying: sharing Konsou and giving it a star.
class FreeWays extends ConsumerWidget {
  const FreeWays({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => StageLeaves(
    child: Row(
      children: [
        Expanded(
          flex: 2,
          child: _Way(
            label: 'Share with friends',
            mark: const AppIcon(
              AppIcons.share,
              size: Tokens.iconSize,
              color: Tokens.onPicture,
            ),
            onPressed: () =>
                unawaited(ref.read(supportActionsProvider).share()),
          ),
        ),
        const SizedBox(width: Tokens.space2),
        Expanded(
          child: _Way(
            label: 'Star',
            mark: const ScoreStar(
              size: Tokens.iconSize,
              color: Tokens.onPicture,
            ),
            onPressed: () => unawaited(ref.read(supportActionsProvider).star()),
          ),
        ),
      ],
    ),
  );
}

class _Way extends StatelessWidget {
  const _Way({
    required this.label,
    required this.mark,
    required this.onPressed,
  });

  final String label;
  final Widget mark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = AppText.label(Tokens.onPicture, size: Tokens.supportText);
    return SolidKey(
      atNight: true,
      onPressed: onPressed,
      child: Container(
        constraints: const BoxConstraints(minHeight: Tokens.touchTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: Tokens.space2,
          vertical: Tokens.space1,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            mark,
            const SizedBox(width: Tokens.space2),
            Flexible(
              child: CapCentered(
                style: style.wrapped,
                child: Text(label, style: style.wrapped),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
