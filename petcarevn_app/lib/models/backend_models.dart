/// Formats a [DateTime] into ISO `DateOnly` (`YYYY-MM-DD`) expected by ASP.NET Core.
String formatDateOnly(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parses an ISO `DateOnly` (`YYYY-MM-DD`) or full ISO `DateTime` string.
DateTime? parseDateOnly(dynamic value) {
  if (value == null) return null;
  final raw = '$value'.trim();
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

/// Matches `PetCareVN_BE.Application.Common.Models.PagedResponse<T>`.
class PagedResponseDto<T> {
  const PagedResponseDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasPreviousPage,
    required this.hasNextPage,
  });

  final List<T> items;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasPreviousPage;
  final bool hasNextPage;

  factory PagedResponseDto.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> item) fromItem,
  ) {
    final rawItems = json['items'];
    final parsedItems = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(fromItem)
            .toList()
        : <T>[];
    return PagedResponseDto<T>(
      items: parsedItems,
      page: (json['page'] as num?)?.toInt() ?? 1,
      pageSize: (json['pageSize'] as num?)?.toInt() ?? 20,
      totalCount: (json['totalCount'] as num?)?.toInt() ?? parsedItems.length,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
      hasPreviousPage: json['hasPreviousPage'] == true,
      hasNextPage: json['hasNextPage'] == true,
    );
  }
}

// ---------------------------------------------------------------------------
// Pet Catalog DTOs (`/api/pet-species`)
// ---------------------------------------------------------------------------

class PetBreedDto {
  const PetBreedDto({
    required this.id,
    required this.speciesId,
    required this.name,
    this.speciesCode,
    this.speciesName,
    this.displayOrder = 0,
    this.status = 'Active',
  });

  final String id;
  final String speciesId;
  final String? speciesCode;
  final String? speciesName;
  final String name;
  final int displayOrder;
  final String status;

  factory PetBreedDto.fromJson(Map<String, dynamic> json) {
    return PetBreedDto(
      id: '${json['id'] ?? ''}',
      speciesId: '${json['speciesId'] ?? ''}',
      speciesCode: json['speciesCode'] as String?,
      speciesName: json['speciesName'] as String?,
      name: (json['name'] as String?) ?? '',
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? 'Active'}',
    );
  }
}

class PetSpeciesDto {
  const PetSpeciesDto({
    required this.id,
    required this.code,
    required this.name,
    this.iconUrl,
    this.displayOrder = 0,
    this.status = 'Active',
    this.breeds = const [],
  });

  final String id;
  final String code;
  final String name;
  final String? iconUrl;
  final int displayOrder;
  final String status;
  final List<PetBreedDto> breeds;

  factory PetSpeciesDto.fromJson(Map<String, dynamic> json) {
    final rawBreeds = json['breeds'];
    return PetSpeciesDto(
      id: '${json['id'] ?? ''}',
      code: (json['code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      iconUrl: json['iconUrl'] as String?,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? 'Active'}',
      breeds: rawBreeds is List
          ? rawBreeds
              .whereType<Map<String, dynamic>>()
              .map(PetBreedDto.fromJson)
              .toList()
          : const [],
    );
  }
}

// ---------------------------------------------------------------------------
// Pets DTOs (`/api/pets`)
// ---------------------------------------------------------------------------

class PetDto {
  const PetDto({
    required this.id,
    required this.name,
    required this.speciesId,
    required this.speciesCode,
    required this.speciesName,
    required this.breedId,
    required this.breedName,
    required this.gender,
    required this.isBirthDateEstimated,
    required this.isNeutered,
    required this.status,
    required this.createdAt,
    this.customBreedName,
    this.dateOfBirth,
    this.weightKg,
    this.allergies,
    this.medicalConditions,
    this.avatarUrl,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String speciesId;
  final String speciesCode;
  final String speciesName;
  final String breedId;
  final String breedName;
  final String? customBreedName;
  final String gender; // "Unknown" | "Male" | "Female"
  final DateTime? dateOfBirth;
  final bool isBirthDateEstimated;
  final double? weightKg;
  final bool isNeutered;
  final String? allergies;
  final String? medicalConditions;
  final String? avatarUrl;
  final String status; // "Active" | "Deceased" | "Deleted"
  final DateTime createdAt;
  final DateTime? updatedAt;

  String get displayBreed =>
      (customBreedName != null && customBreedName!.trim().isNotEmpty)
          ? customBreedName!.trim()
          : breedName;

  factory PetDto.fromJson(Map<String, dynamic> json) {
    return PetDto(
      id: '${json['id'] ?? ''}',
      name: (json['name'] as String?) ?? '',
      speciesId: '${json['speciesId'] ?? ''}',
      speciesCode: (json['speciesCode'] as String?) ?? '',
      speciesName: (json['speciesName'] as String?) ?? '',
      breedId: '${json['breedId'] ?? ''}',
      breedName: (json['breedName'] as String?) ?? '',
      customBreedName: json['customBreedName'] as String?,
      gender: '${json['gender'] ?? 'Unknown'}',
      dateOfBirth: parseDateOnly(json['dateOfBirth']),
      isBirthDateEstimated: json['isBirthDateEstimated'] == true,
      weightKg: (json['weightKg'] as num?)?.toDouble(),
      isNeutered: json['isNeutered'] == true,
      allergies: json['allergies'] as String?,
      medicalConditions: json['medicalConditions'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      status: '${json['status'] ?? 'Active'}',
      createdAt:
          DateTime.tryParse('${json['createdAt'] ?? ''}') ?? DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse('${json['updatedAt']}')
          : null,
    );
  }
}

class CreatePetPayload {
  const CreatePetPayload({
    required this.name,
    required this.breedId,
    this.customBreedName,
    this.gender = 'Unknown',
    this.dateOfBirth,
    this.estimatedAgeMonths,
    this.weightKg,
    this.isNeutered = false,
    this.allergies,
    this.medicalConditions,
  });

  final String name;
  final String breedId;
  final String? customBreedName;
  final String gender; // "Male" | "Female" | "Unknown"
  final DateTime? dateOfBirth;
  final int? estimatedAgeMonths;
  final double? weightKg;
  final bool isNeutered;
  final String? allergies;
  final String? medicalConditions;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'breedId': breedId,
    if (customBreedName != null && customBreedName!.trim().isNotEmpty)
      'customBreedName': customBreedName!.trim(),
    'gender': gender,
    if (dateOfBirth != null) 'dateOfBirth': formatDateOnly(dateOfBirth!),
    if (estimatedAgeMonths != null) 'estimatedAgeMonths': estimatedAgeMonths,
    if (weightKg != null) 'weightKg': weightKg,
    'isNeutered': isNeutered,
    if (allergies != null && allergies!.trim().isNotEmpty)
      'allergies': allergies!.trim(),
    if (medicalConditions != null && medicalConditions!.trim().isNotEmpty)
      'medicalConditions': medicalConditions!.trim(),
  };
}

class PetAvatarDto {
  const PetAvatarDto({required this.avatarUrl});

  final String avatarUrl;

  factory PetAvatarDto.fromJson(Map<String, dynamic> json) {
    return PetAvatarDto(avatarUrl: (json['avatarUrl'] as String?) ?? '');
  }
}

// ---------------------------------------------------------------------------
// Medical Record Types & Records + OCR DTOs
// ---------------------------------------------------------------------------

class MedicalRecordTypeDto {
  const MedicalRecordTypeDto({
    required this.id,
    required this.code,
    required this.name,
    this.iconUrl,
    this.colorHex,
    this.displayOrder = 0,
    this.status = 'Active',
  });

  final String id;
  final String code;
  final String name;
  final String? iconUrl;
  final String? colorHex;
  final int displayOrder;
  final String status;

  factory MedicalRecordTypeDto.fromJson(Map<String, dynamic> json) {
    return MedicalRecordTypeDto(
      id: '${json['id'] ?? ''}',
      code: (json['code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      iconUrl: json['iconUrl'] as String?,
      colorHex: json['colorHex'] as String?,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      status: '${json['status'] ?? 'Active'}',
    );
  }
}

class MedicalRecordDto {
  const MedicalRecordDto({
    required this.id,
    required this.petId,
    required this.recordTypeId,
    required this.recordTypeCode,
    required this.recordTypeName,
    required this.title,
    required this.eventDate,
    required this.status,
    required this.createdAt,
    this.recordTypeIconUrl,
    this.recordTypeColorHex,
    this.nextDueDate,
    this.clinicName,
    this.veterinarianName,
    this.notes,
    this.attachmentUrl,
    this.isCompleted = false,
    this.completedAt,
    this.updatedAt,
  });

  final String id;
  final String petId;
  final String recordTypeId;
  final String recordTypeCode;
  final String recordTypeName;
  final String? recordTypeIconUrl;
  final String? recordTypeColorHex;
  final String title;
  final DateTime eventDate;
  final DateTime? nextDueDate;
  final String? clinicName;
  final String? veterinarianName;
  final String? notes;
  final String? attachmentUrl;
  final bool isCompleted;
  final DateTime? completedAt;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;

  factory MedicalRecordDto.fromJson(Map<String, dynamic> json) {
    return MedicalRecordDto(
      id: '${json['id'] ?? ''}',
      petId: '${json['petId'] ?? ''}',
      recordTypeId: '${json['recordTypeId'] ?? ''}',
      recordTypeCode: (json['recordTypeCode'] as String?) ?? '',
      recordTypeName: (json['recordTypeName'] as String?) ?? '',
      recordTypeIconUrl: json['recordTypeIconUrl'] as String?,
      recordTypeColorHex: json['recordTypeColorHex'] as String?,
      title: (json['title'] as String?) ?? '',
      eventDate: parseDateOnly(json['eventDate']) ?? DateTime.now(),
      nextDueDate: parseDateOnly(json['nextDueDate']),
      clinicName: json['clinicName'] as String?,
      veterinarianName: json['veterinarianName'] as String?,
      notes: json['notes'] as String?,
      attachmentUrl: json['attachmentUrl'] as String?,
      isCompleted: json['isCompleted'] == true,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse('${json['completedAt']}')
          : null,
      status: '${json['status'] ?? 'Active'}',
      createdAt:
          DateTime.tryParse('${json['createdAt'] ?? ''}') ?? DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse('${json['updatedAt']}')
          : null,
    );
  }
}

class CreateMedicalRecordPayload {
  const CreateMedicalRecordPayload({
    required this.recordTypeId,
    required this.title,
    required this.eventDate,
    this.nextDueDate,
    this.clinicName,
    this.veterinarianName,
    this.notes,
  });

  final String recordTypeId;
  final String title;
  final DateTime eventDate;
  final DateTime? nextDueDate;
  final String? clinicName;
  final String? veterinarianName;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'recordTypeId': recordTypeId,
    'title': title.trim(),
    'eventDate': formatDateOnly(eventDate),
    if (nextDueDate != null) 'nextDueDate': formatDateOnly(nextDueDate!),
    if (clinicName != null && clinicName!.trim().isNotEmpty)
      'clinicName': clinicName!.trim(),
    if (veterinarianName != null && veterinarianName!.trim().isNotEmpty)
      'veterinarianName': veterinarianName!.trim(),
    if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
  };
}

class OcrExtractedItemDto {
  const OcrExtractedItemDto({
    required this.recordTypeId,
    required this.recordTypeCode,
    required this.recordTypeName,
    required this.title,
    required this.confidence,
    this.eventDate,
    this.nextDueDate,
    this.clinicName,
    this.veterinarianName,
    this.notes,
    this.lowConfidenceFields = const [],
  });

  final String recordTypeId;
  final String recordTypeCode;
  final String recordTypeName;
  final String title;
  final DateTime? eventDate;
  final DateTime? nextDueDate;
  final String? clinicName;
  final String? veterinarianName;
  final String? notes;
  final double confidence;
  final List<String> lowConfidenceFields;

  factory OcrExtractedItemDto.fromJson(Map<String, dynamic> json) {
    final rawLow = json['lowConfidenceFields'];
    return OcrExtractedItemDto(
      recordTypeId: '${json['recordTypeId'] ?? ''}',
      recordTypeCode: (json['recordTypeCode'] as String?) ?? '',
      recordTypeName: (json['recordTypeName'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      eventDate: parseDateOnly(json['eventDate']),
      nextDueDate: parseDateOnly(json['nextDueDate']),
      clinicName: json['clinicName'] as String?,
      veterinarianName: json['veterinarianName'] as String?,
      notes: json['notes'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      lowConfidenceFields:
          rawLow is List ? rawLow.map((e) => '$e').toList() : const [],
    );
  }
}

class OcrExtractDto {
  const OcrExtractDto({
    this.warnings = const [],
    this.items = const [],
  });

  final List<String> warnings;
  final List<OcrExtractedItemDto> items;

  factory OcrExtractDto.fromJson(Map<String, dynamic> json) {
    final rawWarnings = json['warnings'];
    final rawItems = json['items'];
    return OcrExtractDto(
      warnings: rawWarnings is List
          ? rawWarnings.map((e) => '$e').toList()
          : const [],
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(OcrExtractedItemDto.fromJson)
              .toList()
          : const [],
    );
  }
}

class MedicalRecordAttachmentDto {
  const MedicalRecordAttachmentDto({required this.attachmentUrl});

  final String attachmentUrl;

  factory MedicalRecordAttachmentDto.fromJson(Map<String, dynamic> json) {
    return MedicalRecordAttachmentDto(
      attachmentUrl: (json['attachmentUrl'] as String?) ?? '',
    );
  }
}

// ---------------------------------------------------------------------------
// Pet Share Profile & Public Profile DTOs
// ---------------------------------------------------------------------------

class PetShareProfileDto {
  const PetShareProfileDto({
    required this.petId,
    required this.status,
    required this.showOwnerName,
    required this.showOwnerPhone,
    required this.showCheckupHistory,
    required this.viewCount,
    this.shareToken,
    this.shareUrl,
    this.lastViewedAt,
    this.updatedAt,
  });

  final String petId;
  final String? shareToken;
  final String? shareUrl;
  final String status; // "Disabled" | "Active"
  final bool showOwnerName;
  final bool showOwnerPhone;
  final bool showCheckupHistory;
  final int viewCount;
  final DateTime? lastViewedAt;
  final DateTime? updatedAt;

  bool get isActive => status.toLowerCase() == 'active';

  factory PetShareProfileDto.fromJson(Map<String, dynamic> json) {
    return PetShareProfileDto(
      petId: '${json['petId'] ?? ''}',
      shareToken: json['shareToken'] as String?,
      shareUrl: json['shareUrl'] as String?,
      status: '${json['status'] ?? 'Disabled'}',
      showOwnerName: json['showOwnerName'] == true,
      showOwnerPhone: json['showOwnerPhone'] == true,
      showCheckupHistory: json['showCheckupHistory'] == true,
      viewCount: (json['viewCount'] as num?)?.toInt() ?? 0,
      lastViewedAt: json['lastViewedAt'] != null
          ? DateTime.tryParse('${json['lastViewedAt']}')
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse('${json['updatedAt']}')
          : null,
    );
  }
}

class UpdatePetShareProfilePayload {
  const UpdatePetShareProfilePayload({
    required this.status,
    this.showOwnerName = true,
    this.showOwnerPhone = false,
    this.showCheckupHistory = false,
  });

  final String status; // "Active" | "Disabled"
  final bool showOwnerName;
  final bool showOwnerPhone;
  final bool showCheckupHistory;

  Map<String, dynamic> toJson() => {
    'status': status,
    'showOwnerName': showOwnerName,
    'showOwnerPhone': showOwnerPhone,
    'showCheckupHistory': showCheckupHistory,
  };
}

class PublicMedicalItemDto {
  const PublicMedicalItemDto({
    required this.recordTypeCode,
    required this.recordTypeName,
    required this.title,
    required this.eventDate,
    this.recordTypeColorHex,
    this.nextDueDate,
    this.clinicName,
    this.isUpToDate,
  });

  final String recordTypeCode;
  final String recordTypeName;
  final String? recordTypeColorHex;
  final String title;
  final DateTime eventDate;
  final DateTime? nextDueDate;
  final String? clinicName;
  final bool? isUpToDate;

  factory PublicMedicalItemDto.fromJson(Map<String, dynamic> json) {
    return PublicMedicalItemDto(
      recordTypeCode: (json['recordTypeCode'] as String?) ?? '',
      recordTypeName: (json['recordTypeName'] as String?) ?? '',
      recordTypeColorHex: json['recordTypeColorHex'] as String?,
      title: (json['title'] as String?) ?? '',
      eventDate: parseDateOnly(json['eventDate']) ?? DateTime.now(),
      nextDueDate: parseDateOnly(json['nextDueDate']),
      clinicName: json['clinicName'] as String?,
      isUpToDate: json['isUpToDate'] as bool?,
    );
  }
}

class PublicPetProfileDto {
  const PublicPetProfileDto({
    required this.petName,
    required this.speciesName,
    required this.breedName,
    required this.gender,
    required this.isNeutered,
    required this.status,
    this.weightKg,
    this.allergies,
    this.medicalConditions,
    this.ownerName,
    this.ownerPhone,
    this.vaccinations = const [],
    this.dewormings = const [],
    this.checkups = const [],
  });

  final String petName;
  final String speciesName;
  final String breedName;
  final String gender;
  final double? weightKg;
  final bool isNeutered;
  final String? allergies;
  final String? medicalConditions;
  final String status;
  final String? ownerName;
  final String? ownerPhone;
  final List<PublicMedicalItemDto> vaccinations;
  final List<PublicMedicalItemDto> dewormings;
  final List<PublicMedicalItemDto> checkups;

  factory PublicPetProfileDto.fromJson(Map<String, dynamic> json) {
    final pet = (json['pet'] as Map<String, dynamic>?) ?? const {};
    final contact = json['emergencyContact'] as Map<String, dynamic>?;
    List<PublicMedicalItemDto> parseList(dynamic raw) => raw is List
        ? raw
            .whereType<Map<String, dynamic>>()
            .map(PublicMedicalItemDto.fromJson)
            .toList()
        : const [];

    return PublicPetProfileDto(
      petName: (pet['name'] as String?) ?? '',
      speciesName: (pet['speciesName'] as String?) ?? '',
      breedName: (pet['customBreedName'] as String?)?.isNotEmpty == true
          ? pet['customBreedName'] as String
          : (pet['breedName'] as String?) ?? '',
      gender: '${pet['gender'] ?? 'Unknown'}',
      weightKg: (pet['weightKg'] as num?)?.toDouble(),
      isNeutered: pet['isNeutered'] == true,
      allergies: pet['allergies'] as String?,
      medicalConditions: pet['medicalConditions'] as String?,
      status: '${pet['status'] ?? 'Active'}',
      ownerName: contact?['ownerName'] as String?,
      ownerPhone: contact?['ownerPhone'] as String?,
      vaccinations: parseList(json['vaccinations']),
      dewormings: parseList(json['dewormings']),
      checkups: parseList(json['checkups']),
    );
  }
}
