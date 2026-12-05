import 'package:material_ui/material_ui.dart';

enum PetSpecies {
  dog,
  cat;

  String get label => switch (this) {
    PetSpecies.dog => 'Chó',
    PetSpecies.cat => 'Mèo',
  };

  IconData get icon => switch (this) {
    PetSpecies.dog => Icons.pets_rounded,
    PetSpecies.cat => Icons.cruelty_free_rounded,
  };
}

enum ReminderCategory {
  vaccine,
  deworming,
  checkup;

  String get label => switch (this) {
    ReminderCategory.vaccine => 'Vắc-xin',
    ReminderCategory.deworming => 'Tẩy giun',
    ReminderCategory.checkup => 'Khám định kỳ',
  };

  IconData get icon => switch (this) {
    ReminderCategory.vaccine => Icons.vaccines_rounded,
    ReminderCategory.deworming => Icons.medication_rounded,
    ReminderCategory.checkup => Icons.health_and_safety_rounded,
  };
}

enum HealthStatus {
  safe,
  warning,
  urgent;

  String get label => switch (this) {
    HealthStatus.safe => 'An toàn',
    HealthStatus.warning => 'Sắp đến hạn',
    HealthStatus.urgent => 'Cần tiêm ngay',
  };
}

class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.date,
    required this.weightKg,
    this.note,
  });

  final String id;
  final DateTime date;
  final double weightKg;
  final String? note;
}

class VaccineRecord {
  const VaccineRecord({
    required this.id,
    required this.petId,
    required this.vaccineName,
    required this.diseaseTarget,
    required this.administeredDate,
    required this.nextDueDate,
    required this.clinicName,
    required this.vetName,
    required this.batchNumber,
    this.scannedViaOcr = false,
  });

  final String id;
  final String petId;
  final String vaccineName;
  final String diseaseTarget;
  final DateTime administeredDate;
  final DateTime nextDueDate;
  final String clinicName;
  final String vetName;
  final String batchNumber;
  final bool scannedViaOcr;
}

class CareReminder {
  const CareReminder({
    required this.id,
    required this.petId,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.dueDate,
    required this.clinicName,
    this.isCompleted = false,
    this.completedAt,
    this.doseNote,
  });

  final String id;
  final String petId;
  final String title;
  final String subtitle;
  final ReminderCategory category;
  final DateTime dueDate;
  final String clinicName;
  final bool isCompleted;
  final DateTime? completedAt;
  final String? doseNote;

  HealthStatus statusAt(DateTime reference) {
    if (isCompleted) return HealthStatus.safe;
    final today = DateTime(reference.year, reference.month, reference.day);
    final due = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diffDays = due.difference(today).inDays;
    if (diffDays < 0) return HealthStatus.urgent;
    if (diffDays <= 7) return HealthStatus.warning;
    return HealthStatus.safe;
  }

  CareReminder copyWith({
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return CareReminder(
      id: id,
      petId: petId,
      title: title,
      subtitle: subtitle,
      category: category,
      dueDate: dueDate,
      clinicName: clinicName,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      doseNote: doseNote,
    );
  }
}

class MedicalVisit {
  const MedicalVisit({
    required this.id,
    required this.petId,
    required this.date,
    required this.title,
    required this.clinicName,
    required this.vetName,
    required this.summary,
    this.prescription,
  });

  final String id;
  final String petId;
  final DateTime date;
  final String title;
  final String clinicName;
  final String vetName;
  final String summary;
  final String? prescription;
}

class PetProfile {
  const PetProfile({
    required this.id,
    required this.name,
    required this.species,
    required this.breed,
    required this.gender,
    required this.birthDate,
    required this.microchipId,
    required this.passportNumber,
    required this.isNeutered,
    required this.coatColor,
    required this.allergies,
    required this.primaryClinic,
    required this.clinicPhone,
    required this.avatarBg,
    required this.avatarAccent,
    required this.careStreakDays,
    required this.weightHistory,
  });

  final String id;
  final String name;
  final PetSpecies species;
  final String breed;
  final String gender;
  final DateTime birthDate;
  final String microchipId;
  final String passportNumber;
  final bool isNeutered;
  final String coatColor;
  final String allergies;
  final String primaryClinic;
  final String clinicPhone;
  final Color avatarBg;
  final Color avatarAccent;
  final int careStreakDays;
  final List<WeightEntry> weightHistory;

  double get latestWeightKg =>
      weightHistory.isEmpty ? 0.0 : weightHistory.last.weightKg;

  double? get weightDeltaKg {
    if (weightHistory.length < 2) return null;
    return weightHistory.last.weightKg -
        weightHistory[weightHistory.length - 2].weightKg;
  }

  PetProfile copyWith({
    int? careStreakDays,
    List<WeightEntry>? weightHistory,
  }) {
    return PetProfile(
      id: id,
      name: name,
      species: species,
      breed: breed,
      gender: gender,
      birthDate: birthDate,
      microchipId: microchipId,
      passportNumber: passportNumber,
      isNeutered: isNeutered,
      coatColor: coatColor,
      allergies: allergies,
      primaryClinic: primaryClinic,
      clinicPhone: clinicPhone,
      avatarBg: avatarBg,
      avatarAccent: avatarAccent,
      careStreakDays: careStreakDays ?? this.careStreakDays,
      weightHistory: weightHistory ?? this.weightHistory,
    );
  }
}
