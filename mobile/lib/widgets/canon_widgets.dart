import 'package:material_ui/material_ui.dart';
import '../theme/canon_theme.dart';
import '../utils/helpers.dart';
import 'canon_motion.dart';

class CanonSectionHead extends StatelessWidget {
  const CanonSectionHead({
    super.key,
    required this.title,
    this.trailing,
    this.icon,
    this.expanded,
    this.onToggle,
  });

  final String title;
  final String? trailing;
  final IconData? icon;
  final bool? expanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final row = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: p.muted,
        border: Border(
          top: BorderSide(color: p.border),
          bottom: BorderSide(color: p.border),
        ),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: p.mutedFg),
            const SizedBox(width: 7),
          ],
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: p.mutedFg,
            ),
          ),
          const Spacer(),
          if (trailing != null)
            Text(
              trailing!,
              style: TextStyle(
                fontSize: 11,
                fontFamily: 'monospace',
                color: p.mutedFg,
              ),
            ),
          if (expanded != null && onToggle != null) ...[
            const SizedBox(width: 6),
            AnimatedRotation(
              turns: expanded! ? 0.25 : 0.0,
              duration: CanonCurves.fast,
              curve: Curves.easeOut,
              child: Icon(Icons.chevron_right, size: 16, color: p.primary),
            ),
          ],
        ],
      ),
    );
    if (onToggle == null) return row;
    return InkWell(onTap: onToggle, child: row);
  }
}

class CanonPanel extends StatelessWidget {
  const CanonPanel({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.padding = const EdgeInsets.all(14),
  });

  final String title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: p.muted,
              border: Border(bottom: BorderSide(color: p.border)),
            ),
            child: Row(
              children: [
                Text(
                  title.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: p.mutedFg,
                  ),
                ),
                const Spacer(),
                ?trailing,
              ],
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class CanonSegmented<T> extends StatelessWidget {
  const CanonSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return Container(
      decoration: BoxDecoration(border: Border.all(color: p.borderStrong)),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) Container(width: 1, height: 34, color: p.borderStrong),
            Expanded(
              child: InkWell(
                onTap: () => onChanged(options[i].$1),
                child: AnimatedContainer(
                  duration: CanonCurves.fast,
                  curve: CanonCurves.ease,
                  height: 34,
                  alignment: Alignment.center,
                  color: selected == options[i].$1 ? p.primary : p.card,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: AnimatedDefaultTextStyle(
                    duration: CanonCurves.fast,
                    curve: CanonCurves.ease,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected == options[i].$1 ? p.primaryFg : p.fg,
                    ),
                    child: Text(
                      options[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class CanonStatGrid extends StatelessWidget {
  const CanonStatGrid({super.key, required this.stats, this.columns = 2});

  final List<(String, String)> stats;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < stats.length; i += columns) {
      final slice = stats.sublist(i, (i + columns).clamp(0, stats.length));
      rows.add(
        Container(
          decoration: BoxDecoration(
            border: Border(
              top: i == 0 ? BorderSide(color: p.border) : BorderSide.none,
              bottom: BorderSide(color: p.border),
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                for (var j = 0; j < slice.length; j++) ...[
                  if (j > 0) Container(width: 1, color: p.border),
                  Expanded(
                    child: Container(
                      color: p.card,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            slice[j].$1.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: p.mutedFg,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            slice[j].$2,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: p.fg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: p.border),
          right: BorderSide(color: p.border),
        ),
      ),
      child: Column(children: rows),
    );
  }
}

class CanonCodeBox extends StatelessWidget {
  const CanonCodeBox({
    super.key,
    required this.text,
    this.maxHeight = 260,
    this.color,
  });

  final String text;
  final double maxHeight;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: maxHeight, minHeight: 52),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.bg,
        border: Border.all(color: p.borderStrong),
      ),
      child: SingleChildScrollView(
        child: SelectableText(
          text.isEmpty ? '—' : text,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 12.5,
            height: 1.45,
            color: color ?? p.fg,
          ),
        ),
      ),
    );
  }
}

class CanonCopyBar extends StatelessWidget {
  const CanonCopyBar({
    super.key,
    required this.value,
    this.label = 'Copy Result',
    this.secondaryLabel,
    this.onSecondary,
  });

  final String value;
  final String label;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    return Container(
      decoration: BoxDecoration(border: Border.all(color: p.borderStrong)),
      child: Row(
        children: [
          if (onSecondary != null && secondaryLabel != null) ...[
            Expanded(
              child: InkWell(
                onTap: onSecondary,
                child: Container(
                  height: 44,
                  color: p.muted,
                  alignment: Alignment.center,
                  child: Text(
                    secondaryLabel!,
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.fg),
                  ),
                ),
              ),
            ),
            Container(width: 1, height: 44, color: p.borderStrong),
          ],
          Expanded(
            child: InkWell(
              onTap: value.isEmpty ? null : () => copyWithToast(context, value),
              child: Container(
                height: 44,
                color: value.isEmpty ? p.muted : p.primary,
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.copy, size: 16, color: value.isEmpty ? p.mutedFg : p.primaryFg),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: value.isEmpty ? p.mutedFg : p.primaryFg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CanonBadge extends StatelessWidget {
  const CanonBadge({super.key, required this.text, this.tone});

  final String text;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final p = CanonScope.of(context);
    final c = tone ?? p.fg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        border: Border.all(color: c.withValues(alpha: 0.6)),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: c,
        ),
      ),
    );
  }
}

class CanonToolScroll extends StatelessWidget {
  const CanonToolScroll({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                CanonStaggerIn(
                  delay: Duration(milliseconds: (i * 40).clamp(0, 240)),
                  offsetY: 10,
                  child: children[i],
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
