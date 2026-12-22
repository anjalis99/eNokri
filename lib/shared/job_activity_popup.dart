import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'job_activity_notice.dart';

class JobActivityPopup extends StatefulWidget {
  const JobActivityPopup({
    super.key,
    required this.notice,
    required this.jobTitle,
    required this.onShown,
    required this.onOpen,
    required this.child,
  });

  final JobActivityNotice? notice;
  final String jobTitle;
  final bool Function() onShown;
  final VoidCallback onOpen;
  final Widget child;

  @override
  State<JobActivityPopup> createState() => _JobActivityPopupState();
}

class _JobActivityPopupState extends State<JobActivityPopup> {
  bool _scheduled = false;
  bool _showing = false;

  void _schedule() {
    if (_scheduled || _showing || widget.notice == null) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _show());
  }

  Future<void> _show() async {
    _scheduled = false;
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    final notice = widget.notice;
    if (notice == null) return;
    final jobTitle = widget.jobTitle;
    final open = widget.onOpen;
    if (!widget.onShown()) return;
    _showing = true;
    try {
      final openDetails = await showDialog<bool>(
        context: context,
        builder: (_) => _ActivityDialog(notice: notice, jobTitle: jobTitle.trim()),
      );
      if (mounted && openDetails == true) open();
    } finally {
      if (mounted) setState(() => _showing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ModalRoute.isCurrentOf(context) == true) _schedule();
    return widget.child;
  }
}

class _ActivityDialog extends StatelessWidget {
  const _ActivityDialog({required this.notice, required this.jobTitle});

  final JobActivityNotice notice;
  final String jobTitle;

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF095DA7);
    const ink = Color(0xFF14263D);
    final (icon, accent) = switch (notice) {
      JobActivityNotice.applied => (Icons.person_add_alt_1_rounded, blue),
      JobActivityNotice.replied => (Icons.chat_bubble_outline_rounded, blue),
      JobActivityNotice.shortlisted => (
        Icons.workspace_premium_rounded,
        const Color(0xFF6941B4),
      ),
      JobActivityNotice.hired => (
        Icons.verified_rounded,
        const Color(0xFF087958),
      ),
      JobActivityNotice.rejected => (
        Icons.info_outline_rounded,
        const Color(0xFF52647A),
      ),
    };
    final shortlisted = notice == JobActivityNotice.shortlisted;
    final actionColor = shortlisted ? accent : blue;
    const buttonPadding = EdgeInsets.symmetric(horizontal: 10, vertical: 13);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(13));

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: shortlisted
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFEDE6FF), Colors.white],
                      stops: [0, 0.52],
                    )
                  : null,
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (shortlisted)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.auto_awesome, color: Color(0xFFE59621), size: 20),
                        const SizedBox(width: 12),
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.white,
                          child: CircleAvatar(
                            radius: 34,
                            backgroundColor: accent,
                            child: Icon(icon, color: Colors.white, size: 42),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Icon(Icons.auto_awesome, color: Color(0xFFE59621), size: 20),
                      ],
                    )
                  else
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: accent.withValues(alpha: 0.10),
                      child: Icon(icon, color: accent, size: 30),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    notice.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    notice.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF52647A),
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),
                  if (jobTitle.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: shortlisted
                            ? const Color(0xFFF5F1FF)
                            : const Color(0xFFF2F6FB),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.work_outline_rounded, color: actionColor, size: 21),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              jobTitle,
                              style: const TextStyle(
                                fontSize: 15,
                                color: ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context, false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: actionColor,
                              side: BorderSide(color: actionColor.withValues(alpha: 0.35)),
                              padding: buttonPadding,
                              shape: shape,
                            ),
                            child: Text('ok'.tr, textAlign: TextAlign.center),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: FilledButton.styleFrom(
                              backgroundColor: actionColor,
                              foregroundColor: Colors.white,
                              padding: buttonPadding,
                              shape: shape,
                            ),
                            child: Text(
                              'job_notice_view_details'.tr,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
