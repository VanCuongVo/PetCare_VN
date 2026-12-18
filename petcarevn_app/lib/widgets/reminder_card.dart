import 'package:material_ui/material_ui.dart';

import '../models/pet_models.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';
import '../utils/vn_formatters.dart';
import 'pet_badges.dart';
import 'pet_buttons.dart';
import 'pet_cards.dart';

/// Semantic vaccination/deworming/checkup reminder tile with subtle left status strip.
class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.referenceDate,
    required this.onToggleDone,
    this.onTap,
  });

  final CareReminder reminder;
  final DateTime referenceDate;
  final VoidCallback onToggleDone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;
    final status = reminder.statusAt(referenceDate);

    final (accentColor, surfaceTint) = switch (status) {
      HealthStatus.safe => (semantic.safe, semantic.safeSurface),
      HealthStatus.warning => (semantic.warning, semantic.warningSurface),
      HealthStatus.urgent => (semantic.urgent, semantic.urgentSurface),
    };

    final dueLabel = reminder.isCompleted
        ? 'Đã xong • ${VnFormatters.dateShort(reminder.completedAt ?? reminder.dueDate)}'
        : VnFormatters.relativeDue(reminder.dueDate, referenceDate);

    final actionLabel = switch (reminder.category) {
      ReminderCategory.vaccine => 'Đánh dấu đã tiêm',
      ReminderCategory.deworming => 'Đánh dấu đã tẩy giun',
      ReminderCategory.checkup => 'Đánh dấu đã khám',
    };

    return PetElevatedCard(
      padding: EdgeInsets.zero,
      radius: PetCareRadii.lg,
      borderColor: !reminder.isCompleted && status == HealthStatus.urgent
          ? semantic.urgent.withValues(alpha: 0.32)
          : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: PetCareRadii.lgBorder,
        child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Semantic status left indicator bar
            Container(
              width: 4,
              color: reminder.isCompleted ? semantic.safe : accentColor,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(PetCareSpacing.gutterLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: reminder.isCompleted
                                ? semantic.safeSurface
                                : surfaceTint,
                            borderRadius: PetCareRadii.mdBorder,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            reminder.isCompleted
                                ? Icons.check_circle_rounded
                                : reminder.category.icon,
                            size: 20,
                            color: reminder.isCompleted
                                ? semantic.safe
                                : accentColor,
                          ),
                        ),
                        const SizedBox(width: PetCareSpacing.gutterMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    reminder.categoryLabel,
                                    style: PetCareTypography.labelSm.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                  HealthStatusPill(
                                    status: status,
                                    labelOverride: dueLabel,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                reminder.title,
                                style: PetCareTypography.titleMd.copyWith(
                                  color: colors.onSurface,
                                  decoration: reminder.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                reminder.subtitle,
                                style: PetCareTypography.bodySm.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: PetCareSpacing.gutterMd),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        borderRadius: PetCareRadii.smBorder,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            VnFormatters.dateFull(reminder.dueDate),
                            style: PetCareTypography.monoSm.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                          if (reminder.clinicName.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            Icon(
                              Icons.local_hospital_outlined,
                              size: 13,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                reminder.clinicName,
                                style: PetCareTypography.bodySm.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (reminder.doseNote != null) ...[
                      const SizedBox(height: PetCareSpacing.gutterSm),
                      Text(
                        reminder.doseNote!,
                        style: PetCareTypography.bodySm.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: PetCareSpacing.gutterMd),
                    if (!reminder.isCompleted)
                      PetIconLabelButton(
                        icon: Icons.check_rounded,
                        label: actionLabel,
                        tonal: status == HealthStatus.safe,
                        compact: true,
                        expanded: true,
                        onPressed: onToggleDone,
                      )
                    else
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: onToggleDone,
                          icon: const Icon(Icons.undo_rounded, size: 16),
                          label: const Text('Hoàn tác'),
                          style: TextButton.styleFrom(
                            foregroundColor: colors.onSurfaceVariant,
                            textStyle: PetCareTypography.labelSm,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
