export interface ApiResponse<T> {
  success: boolean;
  statusCode: number;
  errorCode?: string | null;
  message: string;
  data?: T;
  errors?: Record<string, string[]>;
  timestamp?: string;
}

export interface PagedResponse<T> {
  items: T[];
  page: number;
  pageSize: number;
  totalCount: number;
  totalPages: number;
  hasPreviousPage: boolean;
  hasNextPage: boolean;
}

export type CatalogStatus = 'Active' | 'Inactive' | string;

export interface UserProfile {
  id: string;
  fullName: string;
  email: string;
  phoneNumber?: string | null;
  avatarUrl?: string | null;
  role: string;
  isActive: boolean;
  createdAt: string;
  lastLoginAt?: string | null;
}

export interface AuthSession {
  accessToken: string;
  refreshToken: string;
  accessTokenExpiresAt: string;
  refreshTokenExpiresAt: string;
  user: UserProfile;
}

export interface PetBreed {
  id: string;
  speciesId: string;
  speciesCode?: string | null;
  speciesName?: string | null;
  name: string;
  displayOrder: number;
  status: CatalogStatus;
}

export interface PetSpecies {
  id: string;
  code: string;
  name: string;
  iconUrl?: string | null;
  displayOrder: number;
  status: CatalogStatus;
  breeds: PetBreed[];
}

export interface MedicalRecordType {
  id: string;
  code: string;
  name: string;
  iconUrl?: string | null;
  colorHex?: string | null;
  displayOrder: number;
  status: CatalogStatus;
}

export interface UpsertPetSpeciesPayload {
  code: string;
  name: string;
  iconUrl?: string | null;
  displayOrder: number;
  status?: CatalogStatus;
}

export interface UpsertPetBreedPayload {
  speciesId: string;
  name: string;
  displayOrder: number;
  status?: CatalogStatus;
}

export interface UpsertMedicalRecordTypePayload {
  code: string;
  name: string;
  iconUrl?: string | null;
  colorHex?: string | null;
  displayOrder: number;
  status?: CatalogStatus;
}

export interface AdminRouteConfig {
  speciesBase: string;
  breedsBase: string;
  recordTypesBase: string;
  usersBase: string;
}

export interface SwaggerOperationSummary {
  method: string;
  path: string;
  tag: string;
  summary?: string;
}

export interface OcrConfiguration {
  id: string;
  name: string;
  provider: string;
  model: string;
  hasApiKey: boolean;
  apiKeyMasked?: string | null;
  temperature: number;
  confidenceThreshold: number;
  lowConfidenceThreshold: number;
  maxImageSizeMb: number;
  maxItemsPerScan: number;
  timeoutSeconds: number;
  customPromptNotes?: string | null;
  isActive: boolean;
  createdAt: string;
  updatedAt?: string | null;
}

export interface UpsertOcrConfigurationPayload {
  name: string;
  provider: string;
  model: string;
  apiKey?: string | null;
  clearApiKey?: boolean;
  temperature: number;
  confidenceThreshold: number;
  lowConfidenceThreshold: number;
  maxImageSizeMb: number;
  maxItemsPerScan: number;
  timeoutSeconds: number;
  customPromptNotes?: string | null;
  isActive: boolean;
}

export interface OcrDocumentCategory {
  id: string;
  code: string;
  name: string;
  description?: string | null;
  isAllowed: boolean;
  displayOrder: number;
  isActive: boolean;
  createdAt: string;
  updatedAt?: string | null;
}

export interface UpsertOcrDocumentCategoryPayload {
  code: string;
  name: string;
  description?: string | null;
  isAllowed: boolean;
  displayOrder: number;
  isActive: boolean;
}

export type ToxicityCategory = 'FOOD' | 'PLANT' | 'OTHER';
export type ToxicityRiskLevel = 'SAFE' | 'CAUTION' | 'TOXIC';

export interface ToxicityItem {
  id: string;
  code: string;
  nameVi: string;
  nameEn: string;
  aliases?: string | null;
  category: ToxicityCategory;
  dogRiskLevel: ToxicityRiskLevel;
  catRiskLevel: ToxicityRiskLevel;
  summary: string;
  toxicMechanism?: string | null;
  symptoms?: string | null;
  firstAidSteps?: string | null;
  imageUrl?: string | null;
  displayOrder: number;
  isActive: boolean;
  createdAt: string;
  updatedAt?: string | null;
}

export interface UpsertToxicityItemPayload {
  code: string;
  nameVi: string;
  nameEn: string;
  aliases?: string | null;
  category: ToxicityCategory;
  dogRiskLevel: ToxicityRiskLevel;
  catRiskLevel: ToxicityRiskLevel;
  summary: string;
  toxicMechanism?: string | null;
  symptoms?: string | null;
  firstAidSteps?: string | null;
  imageUrl?: string | null;
  displayOrder: number;
  isActive: boolean;
}

export interface SymptomTriageConfig {
  id: string;
  name: string;
  model: string;
  hasCustomApiKey: boolean;
  monthlyFreeQuota: number;
  maxImageSizeMb: number;
  timeoutSeconds: number;
  temperature: number;
  customPromptNotes?: string | null;
  isActive: boolean;
  updatedAt?: string | null;
}

export type AiPackageType = 'CREDIT_PACK' | 'SUBSCRIPTION';

export interface AiPackage {
  id: string;
  code: string;
  name: string;
  packageType: AiPackageType;
  priceVnd: number;
  creditsAmount: number;
  durationDays: number;
  isUnlimited: boolean;
  description?: string | null;
  displayOrder: number;
  isActive: boolean;
  createdAt: string;
  updatedAt?: string | null;
}

export interface UpsertAiPackagePayload {
  code: string;
  name: string;
  packageType: AiPackageType;
  priceVnd: number;
  creditsAmount: number;
  durationDays: number;
  isUnlimited: boolean;
  description?: string | null;
  displayOrder: number;
  isActive: boolean;
}

export interface AiPackageOrder {
  id: string;
  orderCode: string;
  userId: string;
  userEmail: string;
  packageId: string;
  packageCode: string;
  packageName: string;
  packageType: string;
  amountVnd: number;
  paymentMethod: string;
  status: string;
  transferContent?: string | null;
  paidAt?: string | null;
  expiresAt: string;
  createdAt: string;
}

export interface DashboardRecentOrder {
  orderCode: string;
  userEmail: string;
  packageName: string;
  amountVnd: number;
  status: string;
  createdAt: string;
}

export interface DashboardRecentUser {
  fullName: string;
  email: string;
  role: string;
  isActive: boolean;
  createdAt: string;
}

export interface AdminDashboardSummary {
  totalUsers: number;
  activeUsers: number;
  totalPets: number;
  totalMedicalRecords: number;
  completedMedicalRecords: number;
  totalSpecies: number;
  totalBreeds: number;
  totalRecordTypes: number;
  totalToxicityItems: number;
  totalTriageScans: number;
  triageGreenCount: number;
  triageYellowCount: number;
  triageRedCount: number;
  totalAiOrders: number;
  paidAiOrders: number;
  pendingAiOrders: number;
  totalRevenueVnd: number;
  recentOrders: DashboardRecentOrder[];
  recentUsers: DashboardRecentUser[];
}

export interface UpdateSymptomTriageConfigPayload {
  name: string;
  model: string;
  apiKey?: string | null;
  clearApiKey?: boolean;
  monthlyFreeQuota: number;
  maxImageSizeMb: number;
  timeoutSeconds: number;
  temperature: number;
  customPromptNotes?: string | null;
  isActive: boolean;
}
