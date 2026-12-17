// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:aum/aum.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/phrases.dart';
import 'theme.dart';

/// Small uppercase heading above a group.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A figure with a label, as on a dashboard.
class Stat extends StatelessWidget {
  const Stat({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.color,
  });

  final String label;
  final String value;
  final String? caption;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (caption != null)
          Text(
            caption!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

/// AUMs used against AUMs permitted, with the projection to season's end.
class AumBar extends StatelessWidget {
  const AumBar({
    super.key,
    required this.used,
    required this.permitted,
    this.projected,
  });

  final double used;
  final int permitted;
  final int? projected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final max = [
      permitted.toDouble(),
      used,
      (projected ?? 0).toDouble(),
      1.0,
    ].reduce((a, b) => a > b ? a : b);
    final over = used > permitted || (projected ?? 0) > permitted;
    final fill = over ? scheme.tertiary : scheme.primary;
    return SizedBox(
      height: 14,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          double x(double value) => (value / max).clamp(0, 1) * width;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              ),
              if (projected != null)
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: x(projected!.toDouble()),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: fill.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: x(used),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              ),
              if (permitted > 0)
                Positioned(
                  left: x(permitted.toDouble()) - 1.5,
                  top: -4,
                  bottom: -4,
                  width: 3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.onSurface,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The season window with today marked on it.
class SeasonBar extends StatelessWidget {
  const SeasonBar({
    super.key,
    required this.start,
    required this.end,
    required this.today,
  });

  final CalendarDate start;
  final CalendarDate end;
  final CalendarDate today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = start.daysUntil(end).clamp(1, 1 << 20);
    final elapsed = start.daysUntil(today).clamp(0, total);
    final fraction = elapsed / total;
    final style = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 12,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 5,
                    height: 2,
                    child: ColoredBox(color: scheme.outlineVariant),
                  ),
                  Positioned(
                    left: 0,
                    top: 5,
                    height: 2,
                    width: w * fraction,
                    child: ColoredBox(color: scheme.primary),
                  ),
                  if (today >= start && today <= end)
                    Positioned(
                      left: w * fraction - 6,
                      top: 0,
                      width: 12,
                      height: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: scheme.surfaceContainerLowest,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(start.toMonthDay(), style: style),
            const Spacer(),
            Text(end.toMonthDay(), style: style),
          ],
        ),
      ],
    );
  }
}

/// One finding from the permit check.
class FindingTile extends StatelessWidget {
  const FindingTile(this.finding, {super.key, this.dense = false});

  final Finding finding;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (icon, fg, bg) = switch (finding.severity) {
      Severity.error => (
        Icons.block_rounded,
        theme.colorScheme.error,
        dark ? theme.colorScheme.errorContainer : Palette.errorSoft,
      ),
      Severity.warning => (
        Icons.warning_amber_rounded,
        dark ? const Color(0xFFF3C969) : Palette.amber,
        dark ? const Color(0xFF3A2F14) : Palette.amberSoft,
      ),
      Severity.info => (
        Icons.info_outline_rounded,
        theme.colorScheme.primary,
        dark ? theme.colorScheme.surfaceContainerHigh : Palette.okSoft,
      ),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: dense ? 8 : 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              finding.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: dark ? null : Palette.ink,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A round icon for an entry type.
class EntryIcon extends StatelessWidget {
  const EntryIcon(this.type, {super.key, this.size = 40});

  final UseEventType type;
  final double size;

  static IconData iconFor(UseEventType type) => switch (type) {
    UseEventType.turnIn => Icons.login_rounded,
    UseEventType.move => Icons.swap_horiz_rounded,
    UseEventType.takeOff => Icons.logout_rounded,
    UseEventType.loss => Icons.heart_broken_outlined,
    UseEventType.strayIn => Icons.travel_explore_rounded,
    UseEventType.strayOut => Icons.help_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final warm =
        type == UseEventType.loss ||
        type == UseEventType.strayIn ||
        type == UseEventType.strayOut;
    final color = warm ? scheme.tertiary : scheme.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(iconFor(type), size: size * 0.5, color: color),
    );
  }
}

/// "142 pairs" in a pill.
class HeadPill extends StatelessWidget {
  const HeadPill(this.text, {super.key, this.muted = false});

  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: muted
            ? scheme.surfaceContainer
            : scheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: muted ? scheme.onSurfaceVariant : scheme.primary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Shows a short message at the bottom of the screen.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Formats an AUM figure.
String aumText(num value) => Phrases.number(value);
