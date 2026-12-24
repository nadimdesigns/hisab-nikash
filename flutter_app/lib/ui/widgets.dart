import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A card in the app's rounded style; `tone` tints it (green income, rose expense, blue default).
class ToneCard extends StatelessWidget {
  const ToneCard({super.key, required this.child, this.tone = Tone.brand, this.padding = const EdgeInsets.all(18), this.margin});
  final Widget child;
  final Tone tone;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final t = context.tone(tone);
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [t.cardStart, t.cardEnd]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: t.border),
      ),
      child: child,
    );
  }
}

/// A primary-tinted card (same look as the web tint cards).
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.margin, this.onTap});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Like the web tint cards: primary-tinted fill and a slightly darker own-tint border.
    final t = context.tone(Tone.brand);
    final box = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [t.cardStart, t.cardEnd]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.border),
      ),
      child: child,
    );
    return onTap == null ? box : GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: box);
  }
}

/// The big gradient button.
class Cta extends StatelessWidget {
  const Cta({super.key, required this.label, required this.onPressed, this.tone = Tone.brand, this.icon, this.busy = false});
  final String label;
  final VoidCallback? onPressed;
  final Tone tone;
  final String? icon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = context.tone(tone);
    final enabled = onPressed != null && !busy;
    return Opacity(
      opacity: enabled ? 1 : .5,
      child: GestureDetector(
        onTap: enabled ? onPressed : null,
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [t.ctaStart, t.ctaEnd]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: t.ctaEnd.withValues(alpha: .25), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (icon != null) ...[Text(icon!, style: const TextStyle(fontSize: 16)), const SizedBox(width: 8)],
                  Text(label, style: ts(16, weight: FontWeight.w700, color: Colors.white)),
                ]),
        ),
      ),
    );
  }
}

/// Label above a text field, like the web forms.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.number = false,
    this.onChanged,
    this.focusColor,
    this.maxLength,
    this.obscure = false,
    this.prefix,
    this.autofocus = false,
    this.textInputAction,
    this.onSubmitted,
    this.lines = 1,
  });
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool number;
  final ValueChanged<String>? onChanged;
  final Color? focusColor;
  final int? maxLength;
  final bool obscure;
  final String? prefix;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final focus = focusColor ?? Brand.b500;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(left: 4, bottom: 6), child: Text(label, style: ts(12, weight: FontWeight.w600, color: c.muted))),
      TextField(
        controller: controller,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: textInputAction,
        autofocus: autofocus,
        obscureText: obscure,
        maxLength: maxLength,
        minLines: lines,
        maxLines: obscure ? 1 : lines,
        keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : (lines > 1 ? TextInputType.multiline : TextInputType.text),
        style: ts(15, color: c.foreground),
        cursorColor: focus,
        decoration: InputDecoration(
          hintText: hint,
          counterText: '',
          prefixText: prefix,
          fillColor: context.isDark ? Colors.white.withValues(alpha: .10) : Colors.white,
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: focus, width: 1.5)),
        ),
      ),
    ]);
  }
}

/// Text field with suggestions below it as chips (a plain text field: any name may be typed).
class SuggestField extends StatelessWidget {
  const SuggestField({super.key, required this.label, required this.controller, required this.suggestions, this.hint, this.focusColor, this.onChanged});
  final String label;
  final TextEditingController controller;
  final List<String> suggestions;
  final String? hint;
  final Color? focusColor;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, v, _) {
        final q = v.text.trim().toLowerCase();
        final shown = suggestions.where((s) => q.isNotEmpty ? s.toLowerCase().contains(q) && s.toLowerCase() != q : true).take(6).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          LabeledField(label: label, controller: controller, hint: hint, focusColor: focusColor, onChanged: onChanged),
          if (shown.isNotEmpty && q.isNotEmpty || (q.isEmpty && shown.isNotEmpty && suggestions.length <= 6))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                for (final s in shown)
                  GestureDetector(
                    onTap: () {
                      controller.text = s;
                      controller.selection = TextSelection.collapsed(offset: s.length);
                      onChanged?.call(s);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: (focusColor ?? Brand.b500).withValues(alpha: .1), borderRadius: BorderRadius.circular(20)),
                      child: Text(s, style: ts(12, weight: FontWeight.w500, color: context.isDark ? Colors.white : Brand.b800)),
                    ),
                  ),
              ]),
            ),
        ]);
      },
    );
  }
}

/// Two (or more) tabs in a tinted track.
class PillTabs extends StatelessWidget {
  const PillTabs({super.key, required this.labels, required this.index, required this.onChanged, this.tones});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final List<Tone>? tones;

  @override
  Widget build(BuildContext context) {
    final active = context.tone(tones?[index] ?? Tone.brand);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: active.tabTrack, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == index ? (context.isDark ? Colors.white.withValues(alpha: .14) : Colors.white) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: i == index && !context.isDark ? [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 6)] : null,
                ),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(labels[i], maxLines: 1, style: ts(13.5, weight: i == index ? FontWeight.w700 : FontWeight.w500, color: i == index ? context.tone(tones?[i] ?? Tone.brand).fg : context.colors.muted))),
              ),
            ),
          ),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.emoji, required this.text});
  final String emoji;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        child: Column(children: [
          Text(emoji, style: const TextStyle(fontSize: 38)),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: ts(14, color: context.colors.muted)),
        ]),
      );
}

/// Space kept free at the right of a page header for the floating account button (see shell.dart).
const double kAvatarGutter = 44;

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
        child: Row(children: [Expanded(child: Text(text, style: ts(16, weight: FontWeight.w700))), if (trailing != null) trailing!]),
      );
}

void toast(BuildContext context, String title, {String? detail, bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    duration: const Duration(seconds: 3),
    content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: ts(14, weight: FontWeight.w700, color: error ? Brand.rose600 : null)),
      if (detail != null) Text(detail, style: ts(12.5, color: context.colors.muted)),
    ]),
  ));
}

Future<bool> confirm(BuildContext context, String title, {String? body, String yes = 'হ্যাঁ'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: ts(17, weight: FontWeight.w700)),
      content: body == null ? null : Text(body, style: ts(14)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text('না', style: ts(14, weight: FontWeight.w600))),
        TextButton(onPressed: () => Navigator.pop(c, true), child: Text(yes, style: ts(14, weight: FontWeight.w700, color: Brand.rose600))),
      ],
    ),
  );
  return r == true;
}

/// Small round icon + text for list rows.
class EmojiBadge extends StatelessWidget {
  const EmojiBadge(this.emoji, {super.key, this.tone = Tone.brand, this.size = 42});
  final String emoji;
  final Tone tone;
  final double size;
  @override
  Widget build(BuildContext context) {
    final t = context.tone(tone);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: t.cardStart, borderRadius: BorderRadius.circular(size / 3)),
      child: Text(emoji, style: TextStyle(fontSize: size * .45)),
    );
  }
}

/// Bottom sheet that keeps its content (and its CTA) clear of the system navigation bar.
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewPaddingOf(c).bottom + 8), child: builder(c)),
    );

/// Bottom padding for a scrolling tab page, so its last card ends 20 above the bottom nav bar and never touches it.
/// The shell uses `extendBody`, so `MediaQuery.padding.bottom` already includes the nav bar's real height (system
/// gesture / 3-button bar too); 140 is the floor (the old fixed 120 + 20) for the rare case it does not.
double pageBottomPad(BuildContext context) => math.max(140, MediaQuery.of(context).padding.bottom + 20);
