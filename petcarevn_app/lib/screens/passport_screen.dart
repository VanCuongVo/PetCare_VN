import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/pet_models.dart';
import '../state/petcare_store.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_tokens.dart';
import '../theme/petcare_typography.dart';
import '../utils/vn_formatters.dart';
import '../widgets/pet_badges.dart';
import '../widgets/pet_buttons.dart';
import '../widgets/pet_cards.dart';
import '../widgets/pet_illustrations.dart';
import '../widgets/pet_switcher.dart';
import '../widgets/pet_tabs.dart';
import '../widgets/weight_chart.dart';

class PassportScreen extends StatefulWidget {
  const PassportScreen({
    super.key,
    required this.store,
    required this.onOpenOcrScan,
    required this.onOpenAddWeight,
    required this.onOpenAddPet,
    required this.onOpenAddVisit,
    required this.onOpenShareProfile,
  });

  final PetCareStore store;
  final VoidCallback onOpenOcrScan;
  final VoidCallback onOpenAddWeight;
  final VoidCallback onOpenAddPet;
  final VoidCallback onOpenAddVisit;
  final VoidCallback onOpenShareProfile;

  @override
  State<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends State<PassportScreen> {
  int _sectionIndex = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pet = widget.store.activePetOrNull;
    final vaccines = widget.store.activePetVaccines;
    final visits = widget.store.activePetVisits;

    if (pet == null) {
      return SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            PetCareSpacing.pageMargin,
            PetCareSpacing.gutterLg,
            PetCareSpacing.pageMargin,
            PetCareSpacing.bottomNavClearance,
          ),
          children: [
            Text(
              'Hồ sơ sức khỏe',
              style: PetCareTypography.headlineLg.copyWith(
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: PetCareSpacing.gutterLg),
            PetElevatedCard(
              radius: PetCareRadii.xl,
              child: Column(
                children: [
                  const PetIllustrationCard(
                    assetPath: PetCareAssets.vetClinic,
                    height: 164,
                    fullBleed: true,
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                  Text(
                    'Chưa có hộ chiếu thú cưng nào',
                    style: PetCareTypography.titleMd.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Thêm bé cưng để quản lý thông tin y tế, sổ tiêm và chia sẻ hộ chiếu công khai.',
                    style: PetCareTypography.bodySm.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: PetCareSpacing.gutterMd),
                  PetIconLabelButton(
                    icon: Icons.add_rounded,
                    label: 'Thêm bé cưng mới',
                    expanded: true,
                    onPressed: widget.onOpenAddPet,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          PetCareSpacing.pageMargin,
          PetCareSpacing.gutterLg,
          PetCareSpacing.pageMargin,
          PetCareSpacing.bottomNavClearance,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Hồ sơ sức khỏe',
                  style: PetCareTypography.headlineLg.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              PetIconButton(
                icon: Icons.qr_code_2_rounded,
                tooltip: 'Chia sẻ hộ chiếu công khai',
                backgroundColor: colors.primaryContainer,
                iconColor: colors.onPrimaryContainer,
                onPressed: widget.onOpenShareProfile,
              ),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterMd),
          PetSwitcherBar(
            pets: widget.store.pets,
            activePetId: widget.store.activePetId,
            onSelectPet: widget.store.selectPet,
            onAddPet: widget.onOpenAddPet,
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          // Official-style Warm Pet Passport Card (390px overflow-safe)
          _DigitalPassportCard(
            pet: pet,
            referenceDate: widget.store.now,
            overallStatus: widget.store.activePetOverallStatus(),
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          // Segmented icon tabs (`tabs-with-icon`)
          PetIconTabs(
            selectedIndex: _sectionIndex,
            onSelected: (index) => setState(() => _sectionIndex = index),
            items: const [
              PetIconTabItem(
                label: 'Tổng quan',
                icon: Icons.favorite_outline_rounded,
              ),
              PetIconTabItem(
                label: 'Sổ tiêm',
                icon: Icons.vaccines_rounded,
              ),
              PetIconTabItem(
                label: 'Khám bệnh',
                icon: Icons.medical_information_outlined,
              ),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),

          AnimatedSwitcher(
            duration: PetCareMotion.stateChange,
            switchInCurve: PetCareMotion.stateChangeCurve,
            child: switch (_sectionIndex) {
              0 => _OverviewSection(
                key: const ValueKey('passport_overview'),
                pet: pet,
                onOpenAddWeight: widget.onOpenAddWeight,
              ),
              1 => _VaccineBookletSection(
                key: const ValueKey('passport_vaccines'),
                pet: pet,
                vaccines: vaccines,
                onOpenOcrScan: widget.onOpenOcrScan,
              ),
              _ => _MedicalVisitsSection(
                key: const ValueKey('passport_visits'),
                pet: pet,
                visits: visits,
                onOpenAddVisit: widget.onOpenAddVisit,
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _DigitalPassportCard extends StatelessWidget {
  const _DigitalPassportCard({
    required this.pet,
    required this.referenceDate,
    required this.overallStatus,
  });

  final PetProfile pet;
  final DateTime referenceDate;
  final HealthStatus overallStatus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF00685F), Color(0xFF0D9488)],
        ),
        borderRadius: PetCareRadii.xlBorder,
        boxShadow: PetCareShadows.ocrFab,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row safe at 390px
          Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'HỘ CHIẾU THÚ CƯNG • PETCARE VN',
                  style: PetCareTypography.labelSm.copyWith(
                    color: Colors.white.withValues(alpha: 0.92),
                    letterSpacing: 0.6,
                    fontSize: 10.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              HealthStatusPill(status: overallStatus),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: PetCareRadii.lgBorder,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(pet.species.icon, size: 30, color: Colors.white),
              ),
              const SizedBox(width: PetCareSpacing.gutterMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      style: PetCareTypography.headlineLg.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${pet.breed} • ${pet.gender}',
                      style: PetCareTypography.bodySm.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      pet.birthDate != null
                          ? 'Sinh ${VnFormatters.dateFull(pet.birthDate!)} • ${VnFormatters.petAge(pet.birthDate!, referenceDate)}'
                          : 'Chưa cập nhật ngày sinh',
                      style: PetCareTypography.bodySm.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: PetCareSpacing.gutterLg),
          // Stacked crisp monospace identifiers (never truncated!)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.18),
              borderRadius: PetCareRadii.mdBorder,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'SỐ HỘ CHIẾU',
                      style: PetCareTypography.labelSm.copyWith(
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          pet.passportNumber,
                          style: PetCareTypography.monoSm.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 14, color: Colors.white24),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MÃ MICROCHIP',
                            style: PetCareTypography.labelSm.copyWith(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              pet.microchipId,
                              style: PetCareTypography.monoSm.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: PetCareRadii.fullBorder,
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: pet.microchipId));
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Đã sao chép mã microchip ${pet.microchipId}',
                              ),
                            ),
                          );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: PetCareRadii.smBorder,
                        ),
                        child: const Icon(
                          Icons.copy_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({
    super.key,
    required this.pet,
    required this.onOpenAddWeight,
  });

  final PetProfile pet;
  final VoidCallback onOpenAddWeight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Weight card + Add weight action
        PetElevatedCard(
          radius: PetCareRadii.xl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cân nặng gần nhất',
                          style: PetCareTypography.bodySm.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          VnFormatters.weightKg(pet.latestWeightKg),
                          style: PetCareTypography.displayMdMobile.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PetIconLabelButton(
                    icon: Icons.add_rounded,
                    label: 'Thêm cân nặng',
                    tonal: true,
                    compact: true,
                    onPressed: onOpenAddWeight,
                  ),
                ],
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
              PetWeightChart(entries: pet.weightHistory),
            ],
          ),
        ),
        const SizedBox(height: PetCareSpacing.gutterMd),

        // Vital details card mapped 1-to-1 with PetDto from PetCareVN_BE
        PetElevatedCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Thông tin nhận dạng & y tế',
                style: PetCareTypography.titleMd.copyWith(
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: PetCareSpacing.gutterMd),
              _InfoRow(
                label: 'Loài / Giống',
                value: '${pet.displaySpecies} • ${pet.breed}',
              ),
              const Divider(height: 20),
              _InfoRow(
                label: 'Triệt sản',
                value: pet.isNeutered ? 'Đã triệt sản' : 'Chưa triệt sản',
              ),
              const Divider(height: 20),
              _InfoRow(label: 'Lưu ý dị ứng', value: pet.allergies),
              const Divider(height: 20),
              _InfoRow(label: 'Bệnh lý nền', value: pet.medicalConditions),
            ],
          ),
        ),
      ],
    );
  }
}

class _VaccineBookletSection extends StatelessWidget {
  const _VaccineBookletSection({
    super.key,
    required this.pet,
    required this.vaccines,
    required this.onOpenOcrScan,
  });

  final PetProfile pet;
  final List<VaccineRecord> vaccines;
  final VoidCallback onOpenOcrScan;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final semantic = context.semanticColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PetIconLabelButton(
          icon: Icons.document_scanner_rounded,
          label: 'Quét sổ tiêm mới',
          expanded: true,
          onPressed: onOpenOcrScan,
        ),
        const SizedBox(height: PetCareSpacing.gutterMd),
        if (vaccines.isEmpty)
          PetElevatedCard(
            child: Column(
              children: [
                const PetIllustrationCard(
                  assetPath: PetCareAssets.vetClinic,
                  height: 146,
                  fullBleed: true,
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),
                Text(
                  'Chưa có mũi tiêm nào được ghi nhận cho ${pet.name}. Hãy quét sổ tiêm giấy để lưu nhanh.',
                  style: PetCareTypography.bodyMd.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...vaccines.map(
            (record) {
              final metaLine = [
                if (record.clinicName.isNotEmpty) record.clinicName,
                if (record.vetName.isNotEmpty) 'BS. ${record.vetName}',
              ].join(' • ');

              return Padding(
                padding: const EdgeInsets.only(bottom: PetCareSpacing.gutterMd),
                child: PetElevatedCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: semantic.safeSurface,
                              borderRadius: PetCareRadii.mdBorder,
                            ),
                            child: Icon(
                              Icons.verified_rounded,
                              color: semantic.safe,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  record.vaccineName,
                                  style: PetCareTypography.titleMd.copyWith(
                                    color: colors.onSurface,
                                  ),
                                ),
                                Text(
                                  record.diseaseTarget,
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
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: PetCareRadii.smBorder,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _MiniMeta(
                                label: 'Ngày tiêm',
                                value: VnFormatters.dateFull(
                                  record.administeredDate,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _MiniMeta(
                                label: 'Nhắc lại',
                                value: record.nextDueDate != null
                                    ? VnFormatters.dateFull(record.nextDueDate!)
                                    : 'Chưa hẹn',
                              ),
                            ),
                            Expanded(
                              child: _MiniMeta(
                                label: 'Mã loại',
                                value: record.recordTypeCode.isNotEmpty
                                    ? record.recordTypeCode
                                    : '—',
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (metaLine.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          metaLine,
                          style: PetCareTypography.bodySm.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _MedicalVisitsSection extends StatelessWidget {
  const _MedicalVisitsSection({
    super.key,
    required this.pet,
    required this.visits,
    required this.onOpenAddVisit,
  });

  final PetProfile pet;
  final List<MedicalVisit> visits;
  final VoidCallback onOpenAddVisit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PetIconLabelButton(
          icon: Icons.add_rounded,
          label: 'Ghi nhận lần khám mới',
          tonal: true,
          expanded: true,
          onPressed: onOpenAddVisit,
        ),
        const SizedBox(height: PetCareSpacing.gutterMd),
        if (visits.isEmpty)
          PetElevatedCard(
            child: Column(
              children: [
                const PetIllustrationCard(
                  assetPath: PetCareAssets.vetClinic,
                  height: 146,
                  fullBleed: true,
                ),
                const SizedBox(height: PetCareSpacing.gutterMd),
                Text(
                  'Chưa có lịch sử khám bệnh cho ${pet.name}.',
                  style: PetCareTypography.bodyMd.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          ...visits.map(
            (visit) {
              final headerMeta = [
                if (visit.recordTypeName.isNotEmpty) visit.recordTypeName,
                if (visit.clinicName.isNotEmpty) visit.clinicName,
              ].join(' • ');

              return Padding(
                padding: const EdgeInsets.only(bottom: PetCareSpacing.gutterMd),
                child: PetElevatedCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            VnFormatters.dateFull(visit.date),
                            style: PetCareTypography.monoSm.copyWith(
                              color: colors.primary,
                            ),
                          ),
                          if (headerMeta.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                headerMeta,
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
                      const SizedBox(height: 6),
                      Text(
                        visit.title,
                        style: PetCareTypography.titleMd.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      if (visit.summary.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          visit.summary,
                          style: PetCareTypography.bodyMd.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (visit.vetName.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'BS. ${visit.vetName}',
                          style: PetCareTypography.bodySm.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: PetCareTypography.bodySm.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: PetCareTypography.bodyMd.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

class _MiniMeta extends StatelessWidget {
  const _MiniMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: PetCareTypography.bodySm.copyWith(
            fontSize: 11,
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: PetCareTypography.monoSm.copyWith(color: colors.onSurface),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
