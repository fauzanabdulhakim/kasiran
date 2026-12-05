import 'package:material_ui/material_ui.dart';

/// Showcase - Pengganti aman untuk Showcase dari showcaseview
///
/// Widget ini digunakan sebagai pengganti Showcase dari package showcaseview
/// yang menyebabkan crash. Widget ini hanya mengembalikan child tanpa
/// fungsionalitas showcase sampai masalah diselesaikan.
///
/// Nama class dibuat sama dengan aslinya agar tidak perlu mengubah
/// banyak kode, cukup ganti import saja.
class Showcase extends StatelessWidget {
  final Widget child;
  final String? title;
  final String? description;
  final ShapeBorder? targetShapeBorder;
  final BorderRadius? targetBorderRadius;
  final EdgeInsetsGeometry? targetPadding;
  final Color? overlayColor;
  final double? overlayOpacity;
  final TextStyle? titleTextStyle;
  final TextStyle? descTextStyle;
  final Widget? container;
  final bool showArrow;
  final VoidCallback? onTargetClick;
  final VoidCallback? onToolTipClick;
  final bool disposeOnTap;
  final Duration? movingAnimationDuration;
  final bool disableDefaultTargetGestures;
  final Color? tooltipBackgroundColor;
  final Color? textColor;
  final double? blurValue;
  final bool? disableMovingAnimation;
  final VoidCallback? onTargetLongPress;
  final VoidCallback? onTargetDoubleTap;
  final bool? disableBarrierInteraction;
  final Duration? scaleAnimationDuration;
  final Curve? scaleAnimationCurve;
  final Duration? tooltipDuration;
  final TooltipPosition? tooltipPosition;
  final double? targetTooltipGap;
  final dynamic toolTipMargin; // bisa int atau EdgeInsets, diabaikan

  const Showcase({
    super.key,
    required this.child,
    this.title,
    this.description,
    this.targetShapeBorder,
    this.targetBorderRadius,
    this.targetPadding,
    this.overlayColor,
    this.overlayOpacity,
    this.titleTextStyle,
    this.descTextStyle,
    this.container,
    this.showArrow = true,
    this.onTargetClick,
    this.onToolTipClick,
    this.disposeOnTap = false,
    this.movingAnimationDuration,
    this.disableDefaultTargetGestures = false,
    this.tooltipBackgroundColor,
    this.textColor,
    this.blurValue,
    this.disableMovingAnimation,
    this.onTargetLongPress,
    this.onTargetDoubleTap,
    this.disableBarrierInteraction,
    this.scaleAnimationDuration,
    this.scaleAnimationCurve,
    this.tooltipDuration,
    this.tooltipPosition,
    this.targetTooltipGap,
    this.toolTipMargin,
  });

  @override
  Widget build(BuildContext context) {
    // Showcase dinonaktifkan sementara - hanya return child
    return child;
  }
}

/// Dummy TooltipPosition enum untuk kompatibilitas
enum TooltipPosition { top, bottom, left, right }
