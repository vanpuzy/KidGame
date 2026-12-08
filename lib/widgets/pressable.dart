import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// A chunky "3D" surface that sinks when pressed.
class Pressable3D extends StatefulWidget {
  const Pressable3D({
    super.key,
    required this.child,
    required this.face,
    required this.shadow,
    this.border,
    this.onTap,
    this.radius = 16,
    this.depth = 4,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final Widget child;
  final Color face;
  final Color shadow;
  final Color? border;
  final VoidCallback? onTap;
  final double radius;
  final double depth;
  final EdgeInsets padding;

  @override
  State<Pressable3D> createState() => _Pressable3DState();
}

class _Pressable3DState extends State<Pressable3D> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final pressed = _down && enabled;
    final r = BorderRadius.circular(widget.radius);
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 60),
          margin: EdgeInsets.only(top: pressed ? widget.depth : 0),
          padding: EdgeInsets.only(bottom: pressed ? 0 : widget.depth),
          decoration: BoxDecoration(color: widget.shadow, borderRadius: r),
          child: Container(
            padding: widget.padding,
            decoration: BoxDecoration(
              color: widget.face,
              borderRadius: r,
              border: widget.border == null
                  ? null
                  : Border.all(color: widget.border!, width: 2),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Big primary action button ("KIỂM TRA", "TIẾP TỤC"...).
class ChunkyButton extends StatelessWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.green,
    this.shadow = AppColors.greenDark,
    this.textColor = Colors.white,
    this.outlined = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color shadow;
  final Color textColor;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final face = !enabled ? AppColors.grey : (outlined ? Colors.white : color);
    final sh = !enabled ? AppColors.greyMid : (outlined ? AppColors.grey : shadow);
    final fg = !enabled ? AppColors.greyDark : (outlined ? color : textColor);
    return Pressable3D(
      face: face,
      shadow: sh,
      border: outlined && enabled ? AppColors.grey : null,
      onTap: onPressed,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Center(
        child: Text(
          label.toUpperCase(),
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w800,
            // A picture-only button (for children who cannot read yet) is big.
            fontSize: isEmojiText(label) ? 30 : 17,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}

enum TileState { idle, selected, correct, wrong, disabled }

/// Selectable answer tile / word chip.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.child,
    this.state = TileState.idle,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.radius = 14,
  });

  final Widget child;
  final TileState state;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    late Color face, border, shadow, fg;
    switch (state) {
      case TileState.idle:
      case TileState.disabled:
        face = Colors.white;
        border = AppColors.grey;
        shadow = AppColors.grey;
        fg = AppColors.text;
      case TileState.selected:
        face = AppColors.blueLight;
        border = AppColors.blueBorder;
        shadow = AppColors.blueBorder;
        fg = AppColors.blueDark;
      case TileState.correct:
        face = AppColors.greenLight;
        border = AppColors.green;
        shadow = AppColors.greenDark;
        fg = AppColors.greenDark;
      case TileState.wrong:
        face = AppColors.redLight;
        border = AppColors.red;
        shadow = AppColors.redDark;
        fg = AppColors.redDark;
    }
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: state == TileState.disabled ? 0.45 : 1,
      child: Pressable3D(
        face: face,
        border: border,
        shadow: shadow,
        radius: radius,
        padding: padding,
        onTap: state == TileState.disabled ? null : onTap,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: fg, fontWeight: FontWeight.w700),
          child: child,
        ),
      ),
    );
  }
}

/// Keeps content readable on wide (web/tablet) screens.
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.child, this.width = 620});
  final Widget child;
  final double width;

  @override
  Widget build(BuildContext context) => Center(
        // Only as tall as the child, so it can sit in a bottom bar.
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: child,
        ),
      );
}
