// The inbox sheet opened by the bell in the scan header.
//
// It takes its items already built, so the wording and the ordering can be tested
// without a database or a scan history.
import 'package:flutter/material.dart';

import '../services/inbox_service.dart';
import '../theme/app_colors.dart';

class InboxSheet extends StatelessWidget {
  const InboxSheet({super.key, required this.items, this.onOpenHistory});

  final List<InboxItem> items;
  final VoidCallback? onOpenHistory;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_none, color: AppColors.gold, size: 22),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Inbox',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (items.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${items.length}',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            // Some phones show three items or more; the list scrolls instead of
            // clipping, while the header and the footnote stay put.
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (items.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.cardAlt,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'No notifications yet',
                              style: TextStyle(
                                color: AppColors.text,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Saved scans, Gemini notes and answers still '
                              'missing will appear here after your first scan.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final item in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: _InboxTile(
                            item: item,
                            onTap:
                                item.opensHistory && onOpenHistory != null
                                    ? () {
                                      Navigator.of(context).pop();
                                      onOpenHistory!();
                                    }
                                    : null,
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Only facts about your own scans appear here. BananaID does not '
              'send push notifications.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InboxTile extends StatelessWidget {
  const _InboxTile({required this.item, this.onTap});

  final InboxItem item;
  final VoidCallback? onTap;

  (IconData, Color) get _look => switch (item.kind) {
    InboxKind.pendingReview => (Icons.rate_review_outlined, AppColors.gold),
    InboxKind.geminiUnavailable => (
      Icons.cloud_off_outlined,
      AppColors.blue,
    ),
    InboxKind.latestScan => (Icons.history, AppColors.mint),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _look;
    return Material(
      color: AppColors.cardAlt,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.body,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                    ),
                    if (onTap != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Open history',
                        style: TextStyle(
                          color: color,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
