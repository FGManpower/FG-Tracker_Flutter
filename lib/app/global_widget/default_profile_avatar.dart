import 'package:flutter/material.dart';

/// Shared default profile avatar matching the Chat list fallback:
/// light grey background (`Colors.grey.shade200`) with a medium grey
/// `Icons.person` icon (`Colors.grey.shade500`).
class DefaultProfileAvatar extends StatelessWidget {
  final double? size;
  final double? iconSize;
  final bool isCircle;

  const DefaultProfileAvatar({
    super.key,
    this.size,
    this.iconSize,
    this.isCircle = true,
  });

  /// Returns true when [url] is empty, `"null"`, or a known backend
  /// placeholder/default avatar image so callers show [DefaultProfileAvatar]
  /// consistently instead of a mismatched server default PNG.
  static bool isPlaceholderImage(String? url) {
    if (url == null) return true;
    final lower = url.toLowerCase().trim();
    return lower.isEmpty ||
        lower == 'null' ||
        lower == 'undefined' ||
        lower.endsWith('/null') ||
        lower.contains('default-profile') ||
        lower.contains('default_profile') ||
        lower.contains('default-avatar') ||
        lower.contains('default_avatar') ||
        lower.contains('default-group') ||
        lower.contains('default_group') ||
        lower.contains('default.png') ||
        lower.contains('default-image') ||
        lower.contains('default_image');
  }

  @override
  Widget build(BuildContext context) {
    final double? resolvedIconSize =
        iconSize ?? (size != null ? size! * 0.52 : null);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
      ),
      child: Icon(
        Icons.person,
        color: Colors.grey.shade500,
        size: resolvedIconSize,
      ),
    );
  }
}
