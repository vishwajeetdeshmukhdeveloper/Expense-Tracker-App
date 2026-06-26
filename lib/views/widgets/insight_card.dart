import 'package:flutter/material.dart';
import '../../models/insight.dart';
import '../../theme/app_theme.dart';

class InsightCard extends StatelessWidget {
  final Insight insight;

  const InsightCard({super.key, required this.insight});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _getColor(insight.type);

    return Container(
      width: 220,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(insight.emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  insight.title,
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            insight.description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onBackground.withOpacity(0.7),
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Color _getColor(InsightType type) {
    switch (type) {
      case InsightType.overspending:
        return AppTheme.errorColor;
      case InsightType.saving:
        return AppTheme.secondaryColor;
      case InsightType.trend:
        return AppTheme.primaryColor;
      case InsightType.tip:
        return AppTheme.accentColor;
      case InsightType.budget:
        return AppTheme.warningColor;
      case InsightType.achievement:
        return const Color(0xFF8B5CF6);
    }
  }
}
