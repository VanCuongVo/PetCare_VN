import 'package:material_ui/material_ui.dart';

import '../models/pet_models.dart';

/// In-memory reactive store for PetCare VN pet profiles, schedules, and settings.
class PetCareStore extends ChangeNotifier {
  PetCareStore({DateTime? referenceDate})
    : _referenceDate = referenceDate ?? DateTime.now() {
    _seedInitialData();
  }

  final DateTime _referenceDate;
  DateTime get now => _referenceDate;

  final List<PetProfile> _pets = [];
  final List<CareReminder> _reminders = [];
  final List<VaccineRecord> _vaccines = [];
  final List<MedicalVisit> _visits = [];

  late String _activePetId;
  ThemeMode _themeMode = ThemeMode.light;
  bool _remind7DaysBefore = true;
  bool _remind3DaysBefore = true;
  bool _remindDewormingQuarterly = true;
  int _idCounter = 100;

  List<PetProfile> get pets => List.unmodifiable(_pets);
  String get activePetId => _activePetId;
  PetProfile get activePet =>
      _pets.firstWhere((p) => p.id == _activePetId, orElse: () => _pets.first);

  ThemeMode get themeMode => _themeMode;
  bool get remind7DaysBefore => _remind7DaysBefore;
  bool get remind3DaysBefore => _remind3DaysBefore;
  bool get remindDewormingQuarterly => _remindDewormingQuarterly;

  List<CareReminder> remindersFor(String petId) {
    final items = _reminders.where((r) => r.petId == petId).toList();
    items.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return a.dueDate.compareTo(b.dueDate);
    });
    return items;
  }

  List<CareReminder> get activePetReminders => remindersFor(activePet.id);

  List<CareReminder> get activePetPendingReminders =>
      activePetReminders.where((r) => !r.isCompleted).toList();

  int get totalActionableAlerts {
    return _reminders.where((r) {
      if (r.isCompleted) return false;
      final status = r.statusAt(now);
      return status == HealthStatus.urgent || status == HealthStatus.warning;
    }).length;
  }

  List<VaccineRecord> vaccinesFor(String petId) {
    final items = _vaccines.where((v) => v.petId == petId).toList();
    items.sort((a, b) => b.administeredDate.compareTo(a.administeredDate));
    return items;
  }

  List<VaccineRecord> get activePetVaccines => vaccinesFor(activePet.id);

  List<MedicalVisit> visitsFor(String petId) {
    final items = _visits.where((v) => v.petId == petId).toList();
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  List<MedicalVisit> get activePetVisits => visitsFor(activePet.id);

  HealthStatus activePetOverallStatus() {
    final pending = activePetPendingReminders;
    if (pending.any((r) => r.statusAt(now) == HealthStatus.urgent)) {
      return HealthStatus.urgent;
    }
    if (pending.any((r) => r.statusAt(now) == HealthStatus.warning)) {
      return HealthStatus.warning;
    }
    return HealthStatus.safe;
  }

  void selectPet(String petId) {
    if (_activePetId == petId) return;
    _activePetId = petId;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  void setRemind7DaysBefore(bool value) {
    _remind7DaysBefore = value;
    notifyListeners();
  }

  void setRemind3DaysBefore(bool value) {
    _remind3DaysBefore = value;
    notifyListeners();
  }

  void setRemindDewormingQuarterly(bool value) {
    _remindDewormingQuarterly = value;
    notifyListeners();
  }

  void toggleReminderCompleted(String reminderId) {
    final idx = _reminders.indexWhere((r) => r.id == reminderId);
    if (idx == -1) return;
    final current = _reminders[idx];
    final nextCompleted = !current.isCompleted;
    _reminders[idx] = current.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? now : null,
      clearCompletedAt: !nextCompleted,
    );

    if (nextCompleted) {
      final petIdx = _pets.indexWhere((p) => p.id == current.petId);
      if (petIdx != -1) {
        _pets[petIdx] = _pets[petIdx].copyWith(
          careStreakDays: _pets[petIdx].careStreakDays + 1,
        );
      }
      if (current.category == ReminderCategory.vaccine) {
        _vaccines.add(
          VaccineRecord(
            id: 'vac_${_idCounter++}',
            petId: current.petId,
            vaccineName: current.title,
            diseaseTarget: current.subtitle,
            administeredDate: now,
            nextDueDate: DateTime(now.year + 1, now.month, now.day),
            clinicName: current.clinicName,
            vetName: 'BS. Nguyễn Minh Thảo',
            batchNumber: 'VN${now.year}${(now.month * 13).toString().padLeft(2, '0')}A',
          ),
        );
      }
    }
    notifyListeners();
  }

  void addWeightEntry({
    required String petId,
    required double weightKg,
    String? note,
  }) {
    final idx = _pets.indexWhere((p) => p.id == petId);
    if (idx == -1) return;
    final pet = _pets[idx];
    final updated = List<WeightEntry>.from(pet.weightHistory)
      ..add(
        WeightEntry(
          id: 'w_${_idCounter++}',
          date: now,
          weightKg: weightKg,
          note: note?.trim().isEmpty ?? true ? null : note!.trim(),
        ),
      );
    _pets[idx] = pet.copyWith(
      weightHistory: updated,
      careStreakDays: pet.careStreakDays + 1,
    );
    notifyListeners();
  }

  void addReminder({
    required String petId,
    required String title,
    required String subtitle,
    required ReminderCategory category,
    required DateTime dueDate,
    required String clinicName,
    String? doseNote,
  }) {
    _reminders.add(
      CareReminder(
        id: 'rem_${_idCounter++}',
        petId: petId,
        title: title,
        subtitle: subtitle,
        category: category,
        dueDate: dueDate,
        clinicName: clinicName,
        doseNote: doseNote,
      ),
    );
    notifyListeners();
  }

  void saveScannedVaccine({
    required String petId,
    required String vaccineName,
    required String diseaseTarget,
    required DateTime administeredDate,
    required DateTime nextDueDate,
    required String clinicName,
    required String batchNumber,
  }) {
    _vaccines.add(
      VaccineRecord(
        id: 'vac_${_idCounter++}',
        petId: petId,
        vaccineName: vaccineName,
        diseaseTarget: diseaseTarget,
        administeredDate: administeredDate,
        nextDueDate: nextDueDate,
        clinicName: clinicName,
        vetName: 'Xác thực từ sổ tiêm giấy',
        batchNumber: batchNumber,
        scannedViaOcr: true,
      ),
    );

    _reminders.add(
      CareReminder(
        id: 'rem_${_idCounter++}',
        petId: petId,
        title: 'Nhắc mũi $vaccineName',
        subtitle: diseaseTarget,
        category: ReminderCategory.vaccine,
        dueDate: nextDueDate,
        clinicName: clinicName,
        doseNote: 'Tạo tự động từ quét sổ tiêm • Lô $batchNumber',
      ),
    );
    notifyListeners();
  }

  void addMedicalVisit({
    required String petId,
    required String title,
    required String clinicName,
    required String vetName,
    required String summary,
    String? prescription,
  }) {
    _visits.add(
      MedicalVisit(
        id: 'vis_${_idCounter++}',
        petId: petId,
        date: now,
        title: title,
        clinicName: clinicName,
        vetName: vetName,
        summary: summary,
        prescription:
            prescription?.trim().isEmpty ?? true ? null : prescription!.trim(),
      ),
    );
    notifyListeners();
  }

  void addPet({
    required String name,
    required PetSpecies species,
    required String breed,
    required String gender,
    required DateTime birthDate,
    required double weightKg,
    required String coatColor,
    required bool isNeutered,
  }) {
    final id = 'pet_${_idCounter++}';
    final serial = (_idCounter * 17).toString().padLeft(4, '0');
    final newPet = PetProfile(
      id: id,
      name: name,
      species: species,
      breed: breed,
      gender: gender,
      birthDate: birthDate,
      microchipId: '90021500482$serial',
      passportNumber: 'VN-PC-${now.year}-$serial',
      isNeutered: isNeutered,
      coatColor: coatColor,
      allergies: 'Chưa ghi nhận dị ứng',
      primaryClinic: 'Phòng khám Thú y PetPro Q.3',
      clinicPhone: '028 3930 8866',
      avatarBg: species == PetSpecies.dog
          ? const Color(0xFFCCFBF1)
          : const Color(0xFFFEF3C7),
      avatarAccent: species == PetSpecies.dog
          ? const Color(0xFF00685F)
          : const Color(0xFFB45309),
      careStreakDays: 1,
      weightHistory: [
        WeightEntry(
          id: 'w_${_idCounter++}',
          date: now,
          weightKg: weightKg,
          note: 'Cân nặng lúc tạo hộ chiếu',
        ),
      ],
    );
    _pets.add(newPet);
    _activePetId = id;
    notifyListeners();
  }

  void _seedInitialData() {
    final today = DateTime(now.year, now.month, now.day);

    final milo = PetProfile(
      id: 'pet_milo',
      name: 'Milo',
      species: PetSpecies.dog,
      breed: 'Pembroke Welsh Corgi',
      gender: 'Đực',
      birthDate: DateTime(today.year - 2, today.month - 3, 14),
      microchipId: '900215004829104',
      passportNumber: 'VN-PC-2024-0891',
      isNeutered: true,
      coatColor: 'Vàng trắng (Pembroke)',
      allergies: 'Dị ứng nhẹ thịt gà công nghiệp',
      primaryClinic: 'Phòng khám Thú y PetPro Q.3',
      clinicPhone: '028 3930 8866',
      avatarBg: const Color(0xFFCCFBF1),
      avatarAccent: const Color(0xFF00685F),
      careStreakDays: 14,
      weightHistory: [
        WeightEntry(
          id: 'w_1',
          date: today.subtract(const Duration(days: 150)),
          weightKg: 10.6,
          note: 'Khám định kỳ đầu năm',
        ),
        WeightEntry(
          id: 'w_2',
          date: today.subtract(const Duration(days: 112)),
          weightKg: 10.9,
        ),
        WeightEntry(
          id: 'w_3',
          date: today.subtract(const Duration(days: 78)),
          weightKg: 11.2,
        ),
        WeightEntry(
          id: 'w_4',
          date: today.subtract(const Duration(days: 40)),
          weightKg: 11.6,
          note: 'Hơi tăng cân, giảm hạt buổi tối',
        ),
        WeightEntry(
          id: 'w_5',
          date: today.subtract(const Duration(days: 10)),
          weightKg: 11.4,
          note: 'Cân nặng lý tưởng',
        ),
      ],
    );

    final mochi = PetProfile(
      id: 'pet_mochi',
      name: 'Mochi',
      species: PetSpecies.cat,
      breed: 'Mèo Anh lông ngắn (BSH)',
      gender: 'Cái',
      birthDate: DateTime(today.year - 1, today.month - 5, 22),
      microchipId: '900215004917338',
      passportNumber: 'VN-PC-2025-0412',
      isNeutered: true,
      coatColor: 'Xám xanh (Blue)',
      allergies: 'Không có dị ứng đã biết',
      primaryClinic: 'Bệnh viện Thú y Sài Gòn Pet',
      clinicPhone: '028 3512 4999',
      avatarBg: const Color(0xFFFEF3C7),
      avatarAccent: const Color(0xFFB45309),
      careStreakDays: 9,
      weightHistory: [
        WeightEntry(
          id: 'w_m1',
          date: today.subtract(const Duration(days: 120)),
          weightKg: 3.6,
        ),
        WeightEntry(
          id: 'w_m2',
          date: today.subtract(const Duration(days: 84)),
          weightKg: 3.9,
        ),
        WeightEntry(
          id: 'w_m3',
          date: today.subtract(const Duration(days: 45)),
          weightKg: 4.1,
        ),
        WeightEntry(
          id: 'w_m4',
          date: today.subtract(const Duration(days: 8)),
          weightKg: 4.2,
          note: 'Ăn pate đều, lông mượt',
        ),
      ],
    );

    _pets.addAll([milo, mochi]);
    _activePetId = milo.id;

    _reminders.addAll([
      CareReminder(
        id: 'rem_1',
        petId: milo.id,
        title: 'Tiêm nhắc lại vắc-xin 7 bệnh',
        subtitle: 'Care, Parvo, Viêm gan, Ho cũi, Lepto (Vanguard Plus 5/L4)',
        category: ReminderCategory.vaccine,
        dueDate: today.add(const Duration(days: 3)),
        clinicName: 'Phòng khám Thú y PetPro Q.3',
        doseNote: 'Mũi nhắc thường niên • Mang theo sổ tiêm giấy',
      ),
      CareReminder(
        id: 'rem_2',
        petId: milo.id,
        title: 'Tẩy giun định kỳ & phòng ve rận',
        subtitle: 'NexGard Spectra (7,5 – 15 kg) • 1 viên nhai',
        category: ReminderCategory.deworming,
        dueDate: today,
        clinicName: 'Chăm sóc tại nhà',
        doseNote: 'Cho bé ăn sau bữa sáng 30 phút',
      ),
      CareReminder(
        id: 'rem_3',
        petId: milo.id,
        title: 'Tiêm phòng Dại (Rabisin)',
        subtitle: 'Vắc-xin phòng dại bắt buộc hằng năm',
        category: ReminderCategory.vaccine,
        dueDate: today.add(const Duration(days: 42)),
        clinicName: 'Phòng khám Thú y PetPro Q.3',
        doseNote: 'Cấp giấy chứng nhận tiêm phòng',
      ),
      CareReminder(
        id: 'rem_4',
        petId: milo.id,
        title: 'Khám răng miệng & lấy cao răng',
        subtitle: 'Kiểm tra nướu và vệ sinh tai định kỳ',
        category: ReminderCategory.checkup,
        dueDate: today.subtract(const Duration(days: 28)),
        clinicName: 'Phòng khám Thú y PetPro Q.3',
        isCompleted: true,
        completedAt: today.subtract(const Duration(days: 28)),
      ),
      CareReminder(
        id: 'rem_5',
        petId: mochi.id,
        title: 'Tiêm vắc-xin 4 bệnh mèo (Purevax RCPCh)',
        subtitle: 'Giảm bạch cầu, Viêm mũi khí quản, Calici, Chlamydia',
        category: ReminderCategory.vaccine,
        dueDate: today.subtract(const Duration(days: 2)),
        clinicName: 'Bệnh viện Thú y Sài Gòn Pet',
        doseNote: 'Nên đặt lịch sớm trong tuần này',
      ),
      CareReminder(
        id: 'rem_6',
        petId: mochi.id,
        title: 'Nhỏ gáy tẩy giun & rận tai',
        subtitle: 'Revolution Plus cho mèo 2,5 – 5 kg',
        category: ReminderCategory.deworming,
        dueDate: today.add(const Duration(days: 12)),
        clinicName: 'Chăm sóc tại nhà',
        doseNote: 'Không tắm cho bé trong 48 giờ sau khi nhỏ',
      ),
    ]);

    _vaccines.addAll([
      VaccineRecord(
        id: 'vac_1',
        petId: milo.id,
        vaccineName: 'Vanguard Plus 5/L4 (7 bệnh)',
        diseaseTarget: 'Carre, Parvo, Viêm gan, Phó cúm, Lepto',
        administeredDate: today.subtract(const Duration(days: 362)),
        nextDueDate: today.add(const Duration(days: 3)),
        clinicName: 'Phòng khám Thú y PetPro Q.3',
        vetName: 'BS. Nguyễn Minh Thảo',
        batchNumber: 'ZO-2025-8841B',
        scannedViaOcr: true,
      ),
      VaccineRecord(
        id: 'vac_2',
        petId: milo.id,
        vaccineName: 'Rabisin (Phòng Dại)',
        diseaseTarget: 'Virus dại (Rabies)',
        administeredDate: today.subtract(const Duration(days: 323)),
        nextDueDate: today.add(const Duration(days: 42)),
        clinicName: 'Phòng khám Thú y PetPro Q.3',
        vetName: 'BS. Trần Quốc Hưng',
        batchNumber: 'BI-2025-3190R',
      ),
      VaccineRecord(
        id: 'vac_3',
        petId: mochi.id,
        vaccineName: 'Purevax RCPCh (4 bệnh mèo)',
        diseaseTarget: 'Giảm bạch cầu, Calici, Herpes, Chlamydia',
        administeredDate: today.subtract(const Duration(days: 367)),
        nextDueDate: today.subtract(const Duration(days: 2)),
        clinicName: 'Bệnh viện Thú y Sài Gòn Pet',
        vetName: 'BS. Lê Hoàng Yến',
        batchNumber: 'PV-2025-5402C',
        scannedViaOcr: true,
      ),
    ]);

    _visits.addAll([
      MedicalVisit(
        id: 'vis_1',
        petId: milo.id,
        date: today.subtract(const Duration(days: 28)),
        title: 'Khám sức khỏe tổng quát & răng miệng',
        clinicName: 'Phòng khám Thú y PetPro Q.3',
        vetName: 'BS. Nguyễn Minh Thảo',
        summary:
            'Tim phổi ổn định, nhiệt độ 38,5°C. Nướu hồng hào, đã vệ sinh cao răng nhẹ ở hàm dưới.',
        prescription: 'Gel đánh răng enzym Virbac (3 lần/tuần)',
      ),
      MedicalVisit(
        id: 'vis_2',
        petId: milo.id,
        date: today.subtract(const Duration(days: 112)),
        title: 'Kiểm tra da dị ứng nhẹ',
        clinicName: 'Phòng khám Thú y PetPro Q.3',
        vetName: 'BS. Trần Quốc Hưng',
        summary:
            'Mẩn đỏ nhẹ vùng bụng sau khi đổi thức ăn vị gà. Khuyến nghị chuyển sang đạm cá hồi.',
        prescription: 'Dầu cá hồi Omega-3 (1 bơm/ngày trong 30 ngày)',
      ),
      MedicalVisit(
        id: 'vis_3',
        petId: mochi.id,
        date: today.subtract(const Duration(days: 60)),
        title: 'Tái khám sau triệt sản',
        clinicName: 'Bệnh viện Thú y Sài Gòn Pet',
        vetName: 'BS. Lê Hoàng Yến',
        summary: 'Vết mổ liền hoàn toàn, bé ăn uống và vận động bình thường.',
      ),
    ]);
  }
}
