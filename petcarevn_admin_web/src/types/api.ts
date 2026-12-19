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
