import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/community_theme.dart';

Future<bool?> showCommunityFormSheet(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = false,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: dismissible,
  enableDrag: dismissible,
  backgroundColor: CommunityTheme.background,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (context) => Theme(
    data: CommunityTheme.apply(Theme.of(context)),
    child: Builder(builder: builder),
  ),
);

InputDecoration communityFormInput({
  String? hint,
  Widget? trailing,
  String? error,
}) => InputDecoration(
  hintText: hint,
  suffixIcon: trailing,
  errorText: error,
  errorMaxLines: error == null ? null : 3,
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.all(15),
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
);

class CommunityFormSheet extends StatelessWidget {
  const CommunityFormSheet({
    super.key,
    required this.title,
    required this.closeTooltip,
    required this.onClose,
    required this.children,
  });

  final String title;
  final String closeTooltip;
  final VoidCallback? onClose;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AnimatedPadding(
    duration: const Duration(milliseconds: 160),
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragEnd: (details) {
                if ((details.primaryVelocity ?? 0) > 0) onClose?.call();
              },
              child: SizedBox(
                height: 16,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: closeTooltip,
                  onPressed: onClose,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    ),
  );
}

class CommunityFormSubmitButton extends StatelessWidget {
  const CommunityFormSubmitButton({
    super.key,
    required this.onPressed,
    required this.label,
  });

  final VoidCallback? onPressed;
  final String label;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
      backgroundColor: CommunityTheme.action,
      foregroundColor: Colors.white,
      textStyle: const TextStyle(fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    onPressed: onPressed,
    child: Text(label),
  );
}
