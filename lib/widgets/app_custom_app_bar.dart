import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// A reusable custom app bar widget that provides consistent styling across the app.
/// 
/// Features:
/// - Responsive font sizes and icon sizes (tablet/mobile)
/// - Customizable title
/// - Leading icon with callback
/// - Multiple action icons with callbacks
/// - Consistent styling with app theme
/// - Center title option
/// 
/// Example usage:
/// ```dart
/// AppCustomAppBar(
///   title: 'Control Tasks',
///   leadingIcon: 'assets/images/chevron-left.png',
///   onLeadingPressed: () => Navigator.pop(context),
///   actions: [
///     AppBarAction(
///       icon: 'assets/images/search.png',
///       onPressed: () => _toggleSearch(),
///     ),
///     AppBarAction(
///       icon: 'assets/images/sliders.png',
///       onPressed: () => _toggleFilter(),
///     ),
///   ],
///   scale: scale,
///   isTablet: isTablet,
/// )
/// ```
class AppCustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? leadingIcon;
  final VoidCallback? onLeadingPressed;
  final List<AppBarAction> actions;
  final double scale;
  final bool isTablet;
  final bool centerTitle;
  final Color? backgroundColor;
  final Color? titleColor;
  final Color? iconColor;
  final double? toolbarHeight;
  final EdgeInsetsGeometry? titlePadding;
  final EdgeInsetsGeometry? actionsPadding;
  final bool showDrawerButton;
  final VoidCallback? onDrawerPressed;

  const AppCustomAppBar({
    super.key,
    required this.title,
    required this.scale,
    required this.isTablet,
    this.leadingIcon,
    this.onLeadingPressed,
    this.actions = const [],
    this.centerTitle = true,
    this.backgroundColor,
    this.titleColor,
    this.iconColor,
    this.toolbarHeight,
    this.titlePadding,
    this.actionsPadding,
    this.showDrawerButton = false,
    this.onDrawerPressed,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? const Color(0xFF001F54);
    final textColor = titleColor ?? Colors.white;
    final iconTint = iconColor ?? Colors.white;
    final height = toolbarHeight ?? (isTablet ? 90.0 : 70.0);
    final titleFontSize = isTablet ? 26.0 : 20.0;
    final iconSize = isTablet ? 40.0 : 28.0;
    final leadingIconSize = isTablet ? 45.0 : 28.0;

    return AppBar(
      leading: showDrawerButton
          ? IconButton(
              icon: Image.asset(
                'assets/images/align-justify.png',
                width: leadingIconSize,
                height: leadingIconSize,
                color: Colors.white,
              ),
              onPressed: onDrawerPressed,
            )
          : (leadingIcon != null
              ? IconButton(
                  icon: Image.asset(
                    leadingIcon!,
                    width: leadingIconSize,
                    height: leadingIconSize,
                    color: Colors.white,
                  ),
                  onPressed: onLeadingPressed,
                )
              : null),
      toolbarHeight: height,
      backgroundColor: bgColor,
      title: Padding(
        padding: titlePadding ?? const EdgeInsets.all(8.0),
        child: Text(
          title,
          style: GoogleFonts.lato(
            fontSize: titleFontSize,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
      ),
      centerTitle: centerTitle,
      actions: actions.map((action) {
        return Padding(
          padding: actionsPadding ?? EdgeInsets.only(right: isTablet ? 8.0 : 0.0),
          child: IconButton(
            icon: Image.asset(
              action.icon,
              width: iconSize,
              height: iconSize,
              color: iconTint,
            ),
            onPressed: action.onPressed,
          ),
        );
      }).toList(),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight ?? (isTablet ? 90.0 : 70.0));
}

/// Helper class for defining app bar actions
class AppBarAction {
  final String icon;
  final VoidCallback onPressed;

  const AppBarAction({
    required this.icon,
    required this.onPressed,
  });
} 