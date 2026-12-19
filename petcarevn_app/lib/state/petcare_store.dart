import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_models.dart';
import '../models/backend_models.dart';
import '../models/pet_models.dart';
import '../services/petcare_api_service.dart';
import '../services/reminder_notification_service.dart';
import 'auth_store.dart';

/// Reactive store for PetCare VN pet profiles, medical records, schedules, and settings.
///
/// Syncs strictly with `PetCareVN_BE` endpoints (no hardcoded/mock demo data):
/// - `/api/pet-species`
/// - `/api/medical-record-types`
/// - `/api/pets`
/// - `/api/pets/{petId}/medical-records` (+ `/ocr-scan`, `/batch`)
/// - `/api/pets/{petId}/share-profile`
/// - `/api/public/pets/{token}`
class PetCareStore extends ChangeNotifier {
  PetCareStore({
    DateTime? referenceDate,
    AuthStore? authStore,
    PetCareApiService? apiService,
  }) : _referenceDate = referenceDate ?? DateTime.now(),
       _authStore = authStore,
       _api = apiService ??
           PetCareApiService(
             baseUrlProvider:
                 authStore != null ? () => authStore.baseUrl : null,
           ) {
    unawaited(_loadReminderPreferences());
    if (_authStore != null) {
      _lastAuthState = _authStore.isAuthenticated;
      _authStore.addListener(_onAuthChanged);
      if (_authStore.isAuthenticated) {
        syncWithBackend();
      }
    }
  }

  final DateTime _referenceDate;
  final AuthStore? _authStore;
  final PetCareApiService _api;
  bool _lastAuthState = false;

  DateTime get now => _referenceDate;
  PetCareApiService get api => _api;
  AuthStore? get authStore => _authStore;
  bool get isBackendMode => _authStore?.isAuthenticated == true;

  final List<PetProfile> _pets = [];
  final List<CareReminder> _reminders = [];
  final List<VaccineRecord> _vaccines = [];
  final List<MedicalVisit> _visits = [];

  final Map<String, PetDto> _backendPets = {};
  final Map<String, List<MedicalRecordDto>> _backendRecords = {};
  final Map<String, PetShareProfileDto> _shareProfiles = {};
  List<PetSpeciesDto> _catalogSpecies = [];
  List<MedicalRecordTypeDto> _recordTypes = [];

  static const String _prefRemind7Days = 'petcare_remind_7_days';
  static const String _prefRemind3Days = 'petcare_remind_3_days';
  static const String _prefDewormingQuarterly =
      'petcare_deworming_quarterly';

  String _activePetId = '';
  ThemeMode _themeMode = ThemeMode.light;
  bool _remind7DaysBefore = true;
  bool _remind3DaysBefore = true;
  bool _remindDewormingQuarterly = true;
  int _scheduledNotificationCount = 0;
  final Set<String> _autoRepeatedReminderIds = {};
  bool _isSyncing = false;
  String? _syncError;

  @override
  void dispose() {
    _authStore?.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final authed = _authStore?.isAuthenticated == true;

    if (authed && !_lastAuthState) {
      _lastAuthState = true;
      _clearAllLocalData();
      syncWithBackend();
      return;
    }

    if (!authed && _lastAuthState) {
      _lastAuthState = false;
      _clearAllLocalData();
      notifyListeners();
    }
  }

  void _clearAllLocalData() {
    _backendPets.clear();
    _backendRecords.clear();
    _shareProfiles.clear();
    _syncError = null;
    _pets.clear();
    _reminders.clear();
    _vaccines.clear();
    _visits.clear();
    _activePetId = '';
  }

  bool get isSyncing => _isSyncing;
  String? get syncError => _syncError;
  bool get hasPets => _pets.isNotEmpty;
  List<PetProfile> get pets => List.unmodifiable(_pets);
  List<PetSpeciesDto> get catalogSpecies => List.unmodifiable(_catalogSpecies);
  List<MedicalRecordTypeDto> get recordTypes => List.unmodifiable(_recordTypes);
  String get activePetId => _activePetId;

  PetProfile? get activePetOrNull {
    if (_pets.isEmpty) return null;
    return _pets.firstWhere(
      (p) => p.id == _activePetId,
      orElse: () => _pets.first,
    );
  }

  PetProfile get activePet => activePetOrNull!;

  PetDto? backendPetFor(String petId) => _backendPets[petId];
  List<MedicalRecordDto> backendRecordsFor(String petId) =>
      List.unmodifiable(_backendRecords[petId] ?? const []);
  MedicalRecordDto? findBackendRecord(String petId, String rawId) {
    final normalizedId = rawId.startsWith('due_') ? rawId.substring(4) : rawId;
    final list = _backendRecords[petId];
    if (list == null) return null;
    for (final rec in list) {
      if (rec.id == normalizedId) return rec;
    }
    return null;
  }
  PetShareProfileDto? shareProfileFor(String petId) => _shareProfiles[petId];

  ThemeMode get themeMode => _themeMode;
  bool get remind7DaysBefore => _remind7DaysBefore;
  bool get remind3DaysBefore => _remind3DaysBefore;
  bool get remindDewormingQuarterly => _remindDewormingQuarterly;
  int get scheduledNotificationCount => _scheduledNotificationCount;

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

  List<CareReminder> get activePetReminders =>
      hasPets ? remindersFor(activePet.id) : const [];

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

  List<VaccineRecord> get activePetVaccines =>
      hasPets ? vaccinesFor(activePet.id) : const [];

  List<MedicalVisit> visitsFor(String petId) {
    final items = _visits.where((v) => v.petId == petId).toList();
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  List<MedicalVisit> get activePetVisits =>
      hasPets ? visitsFor(activePet.id) : const [];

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

  // -------------------------------------------------------------------------
  // Backend Synchronization (`PetCareVN_BE`)
  // -------------------------------------------------------------------------

  /// Ensures dynamic Admin-managed catalogs (`PetSpecies`, `PetBreeds`, `MedicalRecordTypes`)
  /// are fetched from `PetCareVN_BE`.
  Future<void> ensureCatalogsLoaded({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _catalogSpecies.isNotEmpty &&
        _recordTypes.isNotEmpty) {
      return;
    }
    try {
      final speciesRes = await _api.getActiveSpecies(includeBreeds: true);
      _catalogSpecies = speciesRes.data ?? [];

      final typesRes = await _api.getActiveMedicalRecordTypes();
      _recordTypes = typesRes.data ?? [];
      notifyListeners();
    } on ApiException catch (e) {
      _syncError = e.message;
      notifyListeners();
    } catch (_) {
      // Keep empty catalog list; caller sheets display empty/error state cleanly.
    }
  }

  Future<void> syncWithBackend() async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) return;

    _isSyncing = true;
    _syncError = null;
    if (_backendPets.isEmpty) {
      _pets.clear();
      _reminders.clear();
      _vaccines.clear();
      _visits.clear();
      _activePetId = '';
    }
    notifyListeners();

    try {
      // 1) Load public catalogs (Species + Breeds & MedicalRecordTypes)
      final speciesRes = await _api.getActiveSpecies(includeBreeds: true);
      _catalogSpecies = speciesRes.data ?? [];

      final typesRes = await _api.getActiveMedicalRecordTypes();
      _recordTypes = typesRes.data ?? [];

      // 2) Load authenticated user's pets (`GET /api/pets?status=Active`)
      final petsRes = await auth.runAuthenticated(
        (token) => _api.getMyPets(accessToken: token, status: 'Active'),
      );
      final summaries = petsRes.data ?? [];

      _backendPets.clear();
      _pets.clear();
      _reminders.clear();
      _vaccines.clear();
      _visits.clear();
      _backendRecords.clear();

      for (final summary in summaries) {
        _backendPets[summary.id] = summary;
        _pets.add(_mapPetDtoToProfile(summary));
      }

      if (_pets.isNotEmpty) {
        if (!_pets.any((p) => p.id == _activePetId)) {
          _activePetId = _pets.first.id;
        }
        await _loadPetDetailsAndRecords(_activePetId);
      } else {
        _activePetId = '';
      }
    } on ApiException catch (e) {
      _syncError = e.message;
    } catch (e) {
      _syncError = 'Không thể đồng bộ dữ liệu từ máy chủ: $e';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _loadPetDetailsAndRecords(String petId) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated || petId.isEmpty) return;

    try {
      final detailRes = await auth.runAuthenticated(
        (token) => _api.getMyPetById(accessToken: token, petId: petId),
      );
      if (detailRes.data != null) {
        final dto = detailRes.data!;
        _backendPets[petId] = dto;
        final idx = _pets.indexWhere((p) => p.id == petId);
        if (idx != -1) {
          final existingWeights = _pets[idx].weightHistory;
          _pets[idx] = _mapPetDtoToProfile(
            dto,
            previousWeights: existingWeights,
          );
        }
      }

      final recordsRes = await auth.runAuthenticated(
        (token) => _api.getMedicalTimeline(
          accessToken: token,
          petId: petId,
          page: 1,
          pageSize: 50,
        ),
      );
      final records = recordsRes.data?.items ?? [];
      _applyBackendRecords(petId, records);
      unawaited(rescheduleReminderNotifications());
    } on ApiException catch (e) {
      _syncError = e.message;
    }
  }

  void _applyBackendRecords(String petId, List<MedicalRecordDto> records) {
    _backendRecords[petId] = records;
    _vaccines.removeWhere((v) => v.petId == petId);
    _visits.removeWhere((v) => v.petId == petId);
    _reminders.removeWhere((r) => r.petId == petId);

    for (final rec in records) {
      final category = _categoryFromRecordType(
        rec.recordTypeCode,
        rec.recordTypeName,
      );
      final clinic = rec.clinicName?.trim() ?? '';
      final vet = rec.veterinarianName?.trim() ?? '';
      final notes = rec.notes?.trim() ?? '';

      if (category == ReminderCategory.vaccine) {
        _vaccines.add(
          VaccineRecord(
            id: rec.id,
            petId: petId,
            vaccineName: rec.title,
            diseaseTarget: notes.isNotEmpty ? notes : rec.recordTypeName,
            administeredDate: rec.eventDate,
            nextDueDate: rec.nextDueDate,
            clinicName: clinic,
            vetName: vet,
            recordTypeCode: rec.recordTypeCode.toUpperCase(),
          ),
        );
      } else {
        _visits.add(
          MedicalVisit(
            id: rec.id,
            petId: petId,
            date: rec.eventDate,
            title: rec.title,
            recordTypeName: rec.recordTypeName,
            clinicName: clinic,
            vetName: vet,
            summary: notes,
          ),
        );
      }

      if (rec.nextDueDate != null) {
        final formattedVet = vet.isEmpty
            ? null
            : (vet.toLowerCase().startsWith('bs') ? vet : 'BS. $vet');
        _reminders.add(
          CareReminder(
            id: 'due_${rec.id}',
            petId: petId,
            title: rec.title,
            subtitle: notes.isNotEmpty ? notes : rec.recordTypeName,
            category: category,
            recordTypeName: rec.recordTypeName,
            dueDate: rec.nextDueDate!,
            clinicName: clinic,
            doseNote: formattedVet,
            isCompleted: rec.isCompleted,
            completedAt: rec.completedAt,
          ),
        );
      }
    }
  }

  static PetSpecies resolvePetSpecies(String code, String name) {
    final normalized = '${code.toLowerCase()} ${name.toLowerCase()}';
    if (normalized.contains('cat') || normalized.contains('mèo')) {
      return PetSpecies.cat;
    }
    if (normalized.contains('dog') || normalized.contains('chó')) {
      return PetSpecies.dog;
    }
    return PetSpecies.other;
  }

  PetProfile _mapPetDtoToProfile(
    PetDto dto, {
    List<WeightEntry>? previousWeights,
  }) {
    final species = resolvePetSpecies(dto.speciesCode, dto.speciesName);
    final genderLabel = switch (dto.gender.toLowerCase()) {
      'male' => 'Đực',
      'female' => 'Cái',
      _ => 'Chưa rõ',
    };
    final shortId = dto.id.length >= 8
        ? dto.id.substring(0, 8).toUpperCase()
        : dto.id.toUpperCase();
    final weight = dto.weightKg ?? 0.0;

    List<WeightEntry> weightHistory;
    if (previousWeights != null && previousWeights.isNotEmpty) {
      weightHistory = List<WeightEntry>.from(previousWeights);
      if (weight > 0 &&
          (weightHistory.last.weightKg - weight).abs() > 0.001) {
        weightHistory.add(
          WeightEntry(
            id: 'w_${dto.id}_${weightHistory.length}',
            date: dto.updatedAt ?? dto.createdAt,
            weightKg: weight,
          ),
        );
      }
    } else {
      weightHistory = weight > 0
          ? [
              WeightEntry(
                id: 'w_${dto.id}',
                date: dto.updatedAt ?? dto.createdAt,
                weightKg: weight,
              ),
            ]
          : const [];
    }

    final (bg, accent) = switch (species) {
      PetSpecies.cat => (const Color(0xFFFEF3C7), const Color(0xFFB45309)),
      PetSpecies.dog => (const Color(0xFFCCFBF1), const Color(0xFF00685F)),
      PetSpecies.other => (const Color(0xFFE0E7FF), const Color(0xFF3730A3)),
    };

    return PetProfile(
      id: dto.id,
      name: dto.name,
      species: species,
      speciesName: dto.speciesName,
      breed: dto.displayBreed.isNotEmpty ? dto.displayBreed : dto.speciesName,
      gender: genderLabel,
      birthDate: dto.dateOfBirth,
      isBirthDateEstimated: dto.isBirthDateEstimated,
      microchipId: shortId,
      passportNumber: 'VN-PC-$shortId',
      isNeutered: dto.isNeutered,
      allergies: (dto.allergies != null && dto.allergies!.trim().isNotEmpty)
          ? dto.allergies!.trim()
          : 'Chưa ghi nhận',
      medicalConditions:
          (dto.medicalConditions != null &&
              dto.medicalConditions!.trim().isNotEmpty)
          ? dto.medicalConditions!.trim()
          : 'Chưa ghi nhận',
      avatarUrl: dto.avatarUrl,
      avatarBg: bg,
      avatarAccent: accent,
      weightHistory: weightHistory,
    );
  }

  ReminderCategory _categoryFromRecordType(String code, String name) {
    final normalized = '${code.toLowerCase()} ${name.toLowerCase()}';
    if (normalized.contains('vac') || normalized.contains('tiêm')) {
      return ReminderCategory.vaccine;
    }
    if (normalized.contains('deworm') ||
        normalized.contains('giun') ||
        normalized.contains('ký sinh') ||
        normalized.contains('ve')) {
      return ReminderCategory.deworming;
    }
    return ReminderCategory.checkup;
  }

  String? resolveRecordTypeIdForCategory(ReminderCategory category) {
    if (_recordTypes.isEmpty) return null;
    for (final type in _recordTypes) {
      if (_categoryFromRecordType(type.code, type.name) == category) {
        return type.id;
      }
    }
    return _recordTypes.first.id;
  }

  // -------------------------------------------------------------------------
  // Selection & Settings
  // -------------------------------------------------------------------------

  void selectPet(String petId) {
    if (_activePetId == petId) return;
    _activePetId = petId;
    notifyListeners();
    if (isBackendMode) {
      _loadPetDetailsAndRecords(petId).then((_) => notifyListeners());
    }
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  Future<void> _loadReminderPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _remind7DaysBefore = prefs.getBool(_prefRemind7Days) ?? true;
      _remind3DaysBefore = prefs.getBool(_prefRemind3Days) ?? true;
      _remindDewormingQuarterly =
          prefs.getBool(_prefDewormingQuarterly) ?? true;
      notifyListeners();
      unawaited(rescheduleReminderNotifications());
    } catch (_) {
      // Ignore in widget tests / unsupported environments.
    }
  }

  Future<void> _persistBool(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {
      // Ignore in widget tests / unsupported environments.
    }
  }

  Future<int> rescheduleReminderNotifications() async {
    final count = await ReminderNotificationService.instance.syncReminders(
      reminders: _reminders,
      pets: _pets,
      remind7DaysBefore: _remind7DaysBefore,
      remind3DaysBefore: _remind3DaysBefore,
    );
    if (_scheduledNotificationCount != count) {
      _scheduledNotificationCount = count;
      notifyListeners();
    }
    return count;
  }

  Future<bool> sendTestNotification() async {
    final count = await rescheduleReminderNotifications();
    return ReminderNotificationService.instance.showTestNotification(
      scheduledCount: count,
    );
  }

  void setRemind7DaysBefore(bool value) {
    _remind7DaysBefore = value;
    notifyListeners();
    unawaited(_persistBool(_prefRemind7Days, value));
    unawaited(rescheduleReminderNotifications());
  }

  void setRemind3DaysBefore(bool value) {
    _remind3DaysBefore = value;
    notifyListeners();
    unawaited(_persistBool(_prefRemind3Days, value));
    unawaited(rescheduleReminderNotifications());
  }

  void setRemindDewormingQuarterly(bool value) {
    _remindDewormingQuarterly = value;
    notifyListeners();
    unawaited(_persistBool(_prefDewormingQuarterly, value));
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
    notifyListeners();
    unawaited(rescheduleReminderNotifications());

    if (isBackendMode) {
      final rawRecordId = reminderId.startsWith('due_')
          ? reminderId.substring(4)
          : reminderId;
      if (!rawRecordId.startsWith('auto_deworm_')) {
        unawaited(_persistToggleCompleteOnBackend(
          petId: current.petId,
          recordId: rawRecordId,
          reminderId: reminderId,
          previous: current,
        ));
      }
    }

    if (nextCompleted &&
        _remindDewormingQuarterly &&
        current.category == ReminderCategory.deworming &&
        !_autoRepeatedReminderIds.contains(reminderId)) {
      _autoRepeatedReminderIds.add(reminderId);
      unawaited(_scheduleNextQuarterlyDeworming(current));
    }
  }

  Future<void> _persistToggleCompleteOnBackend({
    required String petId,
    required String recordId,
    required String reminderId,
    required CareReminder previous,
  }) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) return;
    try {
      final res = await auth.runAuthenticated(
        (token) => _api.toggleMedicalRecordComplete(
          accessToken: token,
          petId: petId,
          recordId: recordId,
        ),
      );
      final updatedDto = res.data;
      if (updatedDto != null) {
        final list = _backendRecords[petId];
        if (list != null) {
          final dtoIdx = list.indexWhere((r) => r.id == updatedDto.id);
          if (dtoIdx != -1) {
            list[dtoIdx] = updatedDto;
          }
        }
        final remIdx = _reminders.indexWhere((r) => r.id == reminderId);
        if (remIdx != -1) {
          _reminders[remIdx] = _reminders[remIdx].copyWith(
            isCompleted: updatedDto.isCompleted,
            completedAt: updatedDto.completedAt,
            clearCompletedAt: !updatedDto.isCompleted,
          );
          notifyListeners();
        }
      }
    } catch (_) {
      // Revert optimistic update if backend call fails.
      final remIdx = _reminders.indexWhere((r) => r.id == reminderId);
      if (remIdx != -1) {
        _reminders[remIdx] = previous;
        notifyListeners();
        unawaited(rescheduleReminderNotifications());
      }
    }
  }

  Future<void> _scheduleNextQuarterlyDeworming(CareReminder completed) async {
    final baseDate = DateTime(now.year, now.month, now.day);
    final nextDue = DateTime(baseDate.year, baseDate.month + 3, baseDate.day);

    if (isBackendMode) {
      final typeId = resolveRecordTypeIdForCategory(ReminderCategory.deworming);
      if (typeId != null && typeId.isNotEmpty) {
        final err = await createMedicalRecordAsync(
          petId: completed.petId,
          recordTypeId: typeId,
          category: ReminderCategory.deworming,
          title: completed.title,
          eventDate: baseDate,
          nextDueDate: nextDue,
          clinicName: completed.clinicName.isEmpty ? null : completed.clinicName,
          notes: 'Tự động lặp lịch tẩy giun định kỳ (3 tháng).',
        );
        if (err == null) {
          return;
        }
      }
    }

    _reminders.add(
      CareReminder(
        id: 'auto_deworm_${completed.id}_${nextDue.millisecondsSinceEpoch}',
        petId: completed.petId,
        title: completed.title,
        subtitle: 'Tự động lặp lịch tẩy giun định kỳ (3 tháng).',
        category: ReminderCategory.deworming,
        recordTypeName: completed.recordTypeName,
        dueDate: nextDue,
        clinicName: completed.clinicName,
      ),
    );
    notifyListeners();
    unawaited(rescheduleReminderNotifications());
  }

  // -------------------------------------------------------------------------
  // Backend Mutations (`PetCareVN_BE`)
  // -------------------------------------------------------------------------

  Future<String?> createPetAsync({
    required String name,
    required String breedId,
    required String gender,
    DateTime? birthDate,
    int? estimatedAgeMonths,
    double? weightKg,
    bool isNeutered = false,
    String? customBreedName,
    String? allergies,
    String? medicalConditions,
  }) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) {
      return 'Vui lòng đăng nhập để tạo hồ sơ thú cưng.';
    }
    if (breedId.trim().isEmpty) {
      return 'Vui lòng chọn giống từ danh mục.';
    }

    try {
      final apiGender = switch (gender) {
        'Đực' => 'Male',
        'Cái' => 'Female',
        _ => 'Unknown',
      };
      final res = await auth.runAuthenticated(
        (token) => _api.createPet(
          accessToken: token,
          payload: CreatePetPayload(
            name: name,
            breedId: breedId,
            customBreedName: customBreedName,
            gender: apiGender,
            dateOfBirth: birthDate,
            estimatedAgeMonths: estimatedAgeMonths,
            weightKg: weightKg,
            isNeutered: isNeutered,
            allergies: allergies,
            medicalConditions: medicalConditions,
          ),
        ),
      );
      if (res.data != null) {
        final dto = res.data!;
        _backendPets[dto.id] = dto;
        _pets.add(_mapPetDtoToProfile(dto));
        _activePetId = dto.id;
        notifyListeners();
        return null;
      }
      return 'Máy chủ không trả về dữ liệu thú cưng.';
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> updatePetAsync({
    required String petId,
    required String name,
    required String breedId,
    required String gender,
    DateTime? birthDate,
    double? weightKg,
    bool isNeutered = false,
    String? customBreedName,
    String? allergies,
    String? medicalConditions,
  }) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) {
      return 'Vui lòng đăng nhập để cập nhật hồ sơ thú cưng.';
    }
    if (breedId.trim().isEmpty) {
      return 'Vui lòng chọn giống từ danh mục.';
    }

    try {
      final apiGender = switch (gender) {
        'Đực' => 'Male',
        'Cái' => 'Female',
        _ => 'Unknown',
      };
      final res = await auth.runAuthenticated(
        (token) => _api.updatePet(
          accessToken: token,
          petId: petId,
          payload: CreatePetPayload(
            name: name,
            breedId: breedId,
            customBreedName: customBreedName,
            gender: apiGender,
            dateOfBirth: birthDate,
            weightKg: weightKg,
            isNeutered: isNeutered,
            allergies: allergies,
            medicalConditions: medicalConditions,
          ),
        ),
      );
      if (res.data != null) {
        final dto = res.data!;
        _backendPets[petId] = dto;
        final idx = _pets.indexWhere((p) => p.id == petId);
        if (idx != -1) {
          _pets[idx] = _mapPetDtoToProfile(
            dto,
            previousWeights: _pets[idx].weightHistory,
          );
        }
        notifyListeners();
        return null;
      }
      return 'Máy chủ không trả về dữ liệu sau khi cập nhật.';
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> uploadPetAvatarAsync({
    required String petId,
    required Uint8List bytes,
    required String fileName,
    String mimeType = 'image/jpeg',
  }) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) {
      return 'Vui lòng đăng nhập để tải ảnh đại diện.';
    }
    try {
      await auth.runAuthenticated(
        (token) => _api.uploadPetAvatar(
          accessToken: token,
          petId: petId,
          bytes: bytes,
          fileName: fileName,
          mimeType: mimeType,
        ),
      );
      await _loadPetDetailsAndRecords(petId);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> updatePetWeightAsync({
    required String petId,
    required double weightKg,
    String? note,
  }) async {
    final auth = _authStore;
    final existing = _backendPets[petId];
    if (auth == null || !auth.isAuthenticated || existing == null) {
      return 'Vui lòng đăng nhập để cập nhật cân nặng lên máy chủ.';
    }

    try {
      final res = await auth.runAuthenticated(
        (token) => _api.updatePet(
          accessToken: token,
          petId: petId,
          payload: CreatePetPayload(
            name: existing.name,
            breedId: existing.breedId,
            customBreedName: existing.customBreedName,
            gender: existing.gender,
            dateOfBirth: existing.dateOfBirth,
            weightKg: weightKg,
            isNeutered: existing.isNeutered,
            allergies: existing.allergies,
            medicalConditions: existing.medicalConditions,
          ),
        ),
      );
      if (res.data != null) {
        final dto = res.data!;
        _backendPets[petId] = dto;
        final idx = _pets.indexWhere((p) => p.id == petId);
        if (idx != -1) {
          final pet = _pets[idx];
          final updatedWeights = List<WeightEntry>.from(pet.weightHistory)
            ..add(
              WeightEntry(
                id: 'w_${dto.id}_${pet.weightHistory.length}',
                date: dto.updatedAt ?? now,
                weightKg: weightKg,
                note: note?.trim().isEmpty ?? true ? null : note!.trim(),
              ),
            );
          _pets[idx] = _mapPetDtoToProfile(
            dto,
            previousWeights: updatedWeights,
          );
        }
        notifyListeners();
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> deletePetAsync(String petId) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) {
      return 'Vui lòng đăng nhập để xóa hồ sơ thú cưng.';
    }
    try {
      await auth.runAuthenticated(
        (token) => _api.deletePet(accessToken: token, petId: petId),
      );
      _backendPets.remove(petId);
      _backendRecords.remove(petId);
      _shareProfiles.remove(petId);
      _pets.removeWhere((p) => p.id == petId);
      _reminders.removeWhere((r) => r.petId == petId);
      _vaccines.removeWhere((v) => v.petId == petId);
      _visits.removeWhere((v) => v.petId == petId);
      _activePetId = _pets.isNotEmpty ? _pets.first.id : '';
      notifyListeners();
      if (_activePetId.isNotEmpty) {
        await _loadPetDetailsAndRecords(_activePetId);
        notifyListeners();
      }
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> createMedicalRecordAsync({
    required String petId,
    required ReminderCategory category,
    required String title,
    required DateTime eventDate,
    DateTime? nextDueDate,
    String? clinicName,
    String? veterinarianName,
    String? notes,
    String? recordTypeId,
  }) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) {
      return 'Vui lòng đăng nhập để lưu hồ sơ y tế.';
    }
    if (_recordTypes.isEmpty) {
      await ensureCatalogsLoaded(forceRefresh: true);
    }
    final resolvedTypeId =
        recordTypeId ?? resolveRecordTypeIdForCategory(category);
    if (resolvedTypeId == null || resolvedTypeId.isEmpty) {
      return 'Không tìm thấy danh mục phân loại mốc y tế trên máy chủ.';
    }

    try {
      await auth.runAuthenticated(
        (token) => _api.createMedicalRecord(
          accessToken: token,
          petId: petId,
          payload: CreateMedicalRecordPayload(
            recordTypeId: resolvedTypeId,
            title: title,
            eventDate: eventDate,
            nextDueDate: nextDueDate,
            clinicName: clinicName,
            veterinarianName: veterinarianName,
            notes: notes,
          ),
        ),
      );
      await _loadPetDetailsAndRecords(petId);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> deleteMedicalRecordAsync({
    required String petId,
    required String recordId,
  }) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) {
      return 'Vui lòng đăng nhập để xóa mốc y tế.';
    }
    try {
      await auth.runAuthenticated(
        (token) => _api.deleteMedicalRecord(
          accessToken: token,
          petId: petId,
          recordId: recordId,
        ),
      );
      await _loadPetDetailsAndRecords(petId);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<OcrExtractDto> scanOcrAsync({
    required String petId,
    required Uint8List imageBytes,
    required String fileName,
    String mimeType = 'image/jpeg',
  }) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) {
      throw const ApiException(
        message: 'Cần đăng nhập để sử dụng Gemini OCR trên máy chủ.',
      );
    }
    final res = await auth.runAuthenticated(
      (token) => _api.scanMedicalRecordOcr(
        accessToken: token,
        petId: petId,
        bytes: imageBytes,
        fileName: fileName,
        mimeType: mimeType,
      ),
    );
    return res.data ?? const OcrExtractDto();
  }

  Future<String?> batchSaveMedicalRecordsAsync({
    required String petId,
    required List<CreateMedicalRecordPayload> items,
    Uint8List? attachmentBytes,
    String? attachmentFileName,
  }) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) {
      return 'Cần đăng nhập để lưu hồ sơ lên máy chủ.';
    }
    try {
      await auth.runAuthenticated(
        (token) => _api.batchCreateMedicalRecords(
          accessToken: token,
          petId: petId,
          items: items,
          attachmentBytes: attachmentBytes,
          attachmentFileName: attachmentFileName,
        ),
      );
      await _loadPetDetailsAndRecords(petId);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  // -------------------------------------------------------------------------
  // Pet Share Profile & Public Profile APIs
  // -------------------------------------------------------------------------

  Future<PetShareProfileDto?> loadShareProfileAsync(String petId) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) return null;
    final res = await auth.runAuthenticated(
      (token) => _api.getShareProfile(accessToken: token, petId: petId),
    );
    if (res.data != null) {
      _shareProfiles[petId] = res.data!;
      notifyListeners();
    }
    return res.data;
  }

  Future<PetShareProfileDto?> updateShareProfileAsync({
    required String petId,
    required UpdatePetShareProfilePayload payload,
  }) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) return null;
    final res = await auth.runAuthenticated(
      (token) => _api.upsertShareProfile(
        accessToken: token,
        petId: petId,
        payload: payload,
      ),
    );
    if (res.data != null) {
      _shareProfiles[petId] = res.data!;
      notifyListeners();
    }
    return res.data;
  }

  Future<PetShareProfileDto?> regenerateShareTokenAsync(String petId) async {
    final auth = _authStore;
    if (auth == null || !auth.isAuthenticated) return null;
    final res = await auth.runAuthenticated(
      (token) => _api.regenerateShareToken(accessToken: token, petId: petId),
    );
    if (res.data != null) {
      _shareProfiles[petId] = res.data!;
      notifyListeners();
    }
    return res.data;
  }

  Future<PublicPetProfileDto?> loadPublicProfileAsync(String shareToken) async {
    final res = await _api.getPublicPetProfile(shareToken);
    return res.data;
  }
}
