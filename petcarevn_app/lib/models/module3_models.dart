class ToxicityItemModel {
  const ToxicityItemModel({
    required this.id,
    required this.code,
    required this.nameVi,
    required this.nameEn,
    this.aliases,
    required this.category,
    required this.dogRiskLevel,
    required this.catRiskLevel,
    required this.summary,
    this.toxicMechanism,
    this.symptoms,
    this.firstAidSteps,
    this.displayOrder = 0,
  });

  final String id;
  final String code;
  final String nameVi;
  final String nameEn;
  final String? aliases;
  final String category; // FOOD | PLANT | OTHER
  final String dogRiskLevel; // SAFE | CAUTION | TOXIC
  final String catRiskLevel; // SAFE | CAUTION | TOXIC
  final String summary;
  final String? toxicMechanism;
  final String? symptoms;
  final String? firstAidSteps;
  final int displayOrder;

  factory ToxicityItemModel.fromJson(Map<String, dynamic> json) {
    return ToxicityItemModel(
      id: '${json['id'] ?? ''}',
      code: (json['code'] as String?) ?? '',
      nameVi: (json['nameVi'] as String?) ?? '',
      nameEn: (json['nameEn'] as String?) ?? '',
      aliases: json['aliases'] as String?,
      category: (json['category'] as String?) ?? 'FOOD',
      dogRiskLevel: (json['dogRiskLevel'] as String?) ?? 'SAFE',
      catRiskLevel: (json['catRiskLevel'] as String?) ?? 'SAFE',
      summary: (json['summary'] as String?) ?? '',
      toxicMechanism: json['toxicMechanism'] as String?,
      symptoms: json['symptoms'] as String?,
      firstAidSteps: json['firstAidSteps'] as String?,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'nameVi': nameVi,
        'nameEn': nameEn,
        'aliases': aliases,
        'category': category,
        'dogRiskLevel': dogRiskLevel,
        'catRiskLevel': catRiskLevel,
        'summary': summary,
        'toxicMechanism': toxicMechanism,
        'symptoms': symptoms,
        'firstAidSteps': firstAidSteps,
        'displayOrder': displayOrder,
      };
}

class MatchedToxicityItemModel {
  const MatchedToxicityItemModel({
    required this.code,
    required this.nameVi,
    required this.riskLevelForPet,
    required this.summary,
    this.firstAidSteps,
  });

  final String code;
  final String nameVi;
  final String riskLevelForPet;
  final String summary;
  final String? firstAidSteps;

  factory MatchedToxicityItemModel.fromJson(Map<String, dynamic> json) {
    return MatchedToxicityItemModel(
      code: (json['code'] as String?) ?? '',
      nameVi: (json['nameVi'] as String?) ?? '',
      riskLevelForPet: (json['riskLevelForPet'] as String?) ?? 'CAUTION',
      summary: (json['summary'] as String?) ?? '',
      firstAidSteps: json['firstAidSteps'] as String?,
    );
  }
}

class AiPackageModel {
  const AiPackageModel({
    required this.id,
    required this.code,
    required this.name,
    required this.packageType,
    required this.priceVnd,
    required this.creditsAmount,
    required this.durationDays,
    required this.isUnlimited,
    this.description,
  });

  final String id;
  final String code;
  final String name;
  final String packageType;
  final double priceVnd;
  final int creditsAmount;
  final int durationDays;
  final bool isUnlimited;
  final String? description;

  factory AiPackageModel.fromJson(Map<String, dynamic> json) {
    return AiPackageModel(
      id: '${json['id'] ?? ''}',
      code: (json['code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      packageType: (json['packageType'] as String?) ?? 'CREDIT_PACK',
      priceVnd: (json['priceVnd'] as num?)?.toDouble() ?? 0,
      creditsAmount: (json['creditsAmount'] as num?)?.toInt() ?? 0,
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 0,
      isUnlimited: json['isUnlimited'] == true,
      description: json['description'] as String?,
    );
  }
}

class AiPackageOrderModel {
  const AiPackageOrderModel({
    required this.id,
    required this.orderCode,
    required this.packageName,
    required this.amountVnd,
    required this.status,
    required this.transferContent,
    required this.createdAt,
  });

  final String id;
  final String orderCode;
  final String packageName;
  final double amountVnd;
  final String status;
  final String transferContent;
  final DateTime createdAt;

  factory AiPackageOrderModel.fromJson(Map<String, dynamic> json) {
    return AiPackageOrderModel(
      id: '${json['id'] ?? ''}',
      orderCode: (json['orderCode'] as String?) ?? '',
      packageName: (json['packageName'] as String?) ?? '',
      amountVnd: (json['amountVnd'] as num?)?.toDouble() ?? 0,
      status: (json['status'] as String?) ?? 'PENDING',
      transferContent:
          (json['transferContent'] as String?) ?? '${json['orderCode'] ?? ''}',
      createdAt:
          DateTime.tryParse('${json['createdAt'] ?? ''}') ?? DateTime.now(),
    );
  }
}

class SymptomTriageQuotaModel {
  const SymptomTriageQuotaModel({
    required this.periodKey,
    required this.usedCount,
    required this.monthlyQuotaLimit,
    required this.remainingQuota,
    required this.resetDate,
    this.freeRemaining = 0,
    this.bonusCredits = 0,
    this.totalAvailableCredits = 0,
    this.isUnlimited = false,
  });

  final String periodKey;
  final int usedCount;
  final int monthlyQuotaLimit;
  final int remainingQuota;
  final String resetDate;
  final int freeRemaining;
  final int bonusCredits;
  final int totalAvailableCredits;
  final bool isUnlimited;

  factory SymptomTriageQuotaModel.fromJson(Map<String, dynamic> json) {
    final rem = (json['remainingQuota'] as num?)?.toInt() ?? 0;
    final freeRem = (json['freeRemaining'] as num?)?.toInt() ?? rem;
    final bonus = (json['bonusCredits'] as num?)?.toInt() ?? 0;
    return SymptomTriageQuotaModel(
      periodKey: (json['periodKey'] as String?) ?? '',
      usedCount: (json['usedCount'] as num?)?.toInt() ?? 0,
      monthlyQuotaLimit: (json['monthlyQuotaLimit'] as num?)?.toInt() ?? 5,
      remainingQuota: rem,
      resetDate: (json['resetDate'] as String?) ?? '',
      freeRemaining: freeRem,
      bonusCredits: bonus,
      totalAvailableCredits:
          (json['totalAvailableCredits'] as num?)?.toInt() ?? (freeRem + bonus),
      isUnlimited: json['isUnlimited'] == true,
    );
  }
}

class SymptomTriageResultModel {
  const SymptomTriageResultModel({
    required this.id,
    required this.petId,
    required this.symptomsText,
    required this.riskLevel,
    required this.riskLabel,
    required this.summary,
    required this.possibleCauses,
    required this.homeCareTips,
    required this.redFlags,
    this.matchedToxicityItems = const [],
    this.quotaSource = 'FREE_MONTHLY',
    required this.disclaimer,
    this.attachmentUrl,
    required this.confidence,
    required this.remainingQuota,
    required this.monthlyQuotaLimit,
    this.bonusCredits = 0,
    this.totalAvailableCredits = 0,
    this.isUnlimited = false,
    required this.resetDate,
    required this.createdAt,
  });

  final String id;
  final String petId;
  final String symptomsText;
  final String riskLevel; // GREEN | YELLOW | RED
  final String riskLabel;
  final String summary;
  final List<String> possibleCauses;
  final List<String> homeCareTips;
  final List<String> redFlags;
  final List<MatchedToxicityItemModel> matchedToxicityItems;
  final String quotaSource;
  final String disclaimer;
  final String? attachmentUrl;
  final double confidence;
  final int remainingQuota;
  final int monthlyQuotaLimit;
  final int bonusCredits;
  final int totalAvailableCredits;
  final bool isUnlimited;
  final String resetDate;
  final DateTime createdAt;

  static const String defaultDisclaimer =
      'Kết quả phân tích bởi AI chỉ mang tính chất tham khảo sơ bộ, không thay thế chẩn đoán hay chỉ định điều trị của bác sĩ thú y.';

  factory SymptomTriageResultModel.fromJson(Map<String, dynamic> json) {
    final rem = (json['remainingQuota'] as num?)?.toInt() ?? 0;
    final bonus = (json['bonusCredits'] as num?)?.toInt() ?? 0;
    return SymptomTriageResultModel(
      id: '${json['id'] ?? ''}',
      petId: '${json['petId'] ?? ''}',
      symptomsText: (json['symptomsText'] as String?) ?? '',
      riskLevel: (json['riskLevel'] as String?) ?? 'YELLOW',
      riskLabel: (json['riskLabel'] as String?) ?? 'Nên đi khám trong 24 giờ',
      summary: (json['summary'] as String?) ?? '',
      possibleCauses: (json['possibleCauses'] as List<dynamic>? ?? const [])
          .map((e) => '$e')
          .toList(),
      homeCareTips: (json['homeCareTips'] as List<dynamic>? ?? const [])
          .map((e) => '$e')
          .toList(),
      redFlags: (json['redFlags'] as List<dynamic>? ?? const [])
          .map((e) => '$e')
          .toList(),
      matchedToxicityItems:
          (json['matchedToxicityItems'] as List<dynamic>? ?? const [])
              .map((e) =>
                  MatchedToxicityItemModel.fromJson(e as Map<String, dynamic>))
              .toList(),
      quotaSource: (json['quotaSource'] as String?) ?? 'FREE_MONTHLY',
      disclaimer: (json['disclaimer'] as String?) ?? defaultDisclaimer,
      attachmentUrl: json['attachmentUrl'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      remainingQuota: rem,
      monthlyQuotaLimit: (json['monthlyQuotaLimit'] as num?)?.toInt() ?? 5,
      bonusCredits: bonus,
      totalAvailableCredits:
          (json['totalAvailableCredits'] as num?)?.toInt() ?? (rem + bonus),
      isUnlimited: json['isUnlimited'] == true,
      resetDate: (json['resetDate'] as String?) ?? '',
      createdAt:
          DateTime.tryParse('${json['createdAt'] ?? ''}') ?? DateTime.now(),
    );
  }
}

/// Normalizes Vietnamese text (lowercase + strip diacritics) for instant offline search.
String normalizeViSearch(String input) {
  var s = input.trim().toLowerCase();
  const replacements = <String, String>{
    'à': 'a', 'á': 'a', 'ạ': 'a', 'ả': 'a', 'ã': 'a',
    'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ậ': 'a', 'ẩ': 'a', 'ẫ': 'a',
    'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ặ': 'a', 'ẳ': 'a', 'ẵ': 'a',
    'è': 'e', 'é': 'e', 'ẹ': 'e', 'ẻ': 'e', 'ẽ': 'e',
    'ê': 'e', 'ề': 'e', 'ế': 'e', 'ệ': 'e', 'ể': 'e', 'ễ': 'e',
    'ì': 'i', 'í': 'i', 'ị': 'i', 'ỉ': 'i', 'ĩ': 'i',
    'ò': 'o', 'ó': 'o', 'ọ': 'o', 'ỏ': 'o', 'õ': 'o',
    'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ộ': 'o', 'ổ': 'o', 'ỗ': 'o',
    'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ợ': 'o', 'ở': 'o', 'ỡ': 'o',
    'ù': 'u', 'ú': 'u', 'ụ': 'u', 'ủ': 'u', 'ũ': 'u',
    'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ự': 'u', 'ử': 'u', 'ữ': 'u',
    'ỳ': 'y', 'ý': 'y', 'ỵ': 'y', 'ỷ': 'y', 'ỹ': 'y',
    'đ': 'd',
  };
  replacements.forEach((k, v) {
    s = s.replaceAll(k, v);
  });
  return s;
}
