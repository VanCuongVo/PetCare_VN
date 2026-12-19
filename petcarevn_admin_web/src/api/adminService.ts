import type {
  AuthSession,
  CatalogStatus,
  MedicalRecordType,
  OcrConfiguration,
  OcrDocumentCategory,
  PagedResponse,
  PetBreed,
  PetSpecies,
  UpsertMedicalRecordTypePayload,
  UpsertOcrConfigurationPayload,
  UpsertOcrDocumentCategoryPayload,
  UpsertPetBreedPayload,
  UpsertPetSpeciesPayload,
  UserProfile,
} from '../types/api';
import {
  apiRequest,
  apiRequestWithFallback,
  getStoredRouteConfig,
} from './client';

function unwrapListOrPaged<T>(raw: unknown): PagedResponse<T> {
  if (Array.isArray(raw)) {
    return {
      items: raw as T[],
      page: 1,
      pageSize: raw.length || 20,
      totalCount: raw.length,
      totalPages: 1,
      hasPreviousPage: false,
      hasNextPage: false,
    };
  }
  if (raw && typeof raw === 'object' && 'items' in raw) {
    const paged = raw as Partial<PagedResponse<T>>;
    const items = Array.isArray(paged.items) ? paged.items : [];
    return {
      items,
      page: paged.page ?? 1,
      pageSize: paged.pageSize ?? 20,
      totalCount: paged.totalCount ?? items.length,
      totalPages: paged.totalPages ?? 1,
      hasPreviousPage: Boolean(paged.hasPreviousPage),
      hasNextPage: Boolean(paged.hasNextPage),
    };
  }
  return {
    items: [],
    page: 1,
    pageSize: 20,
    totalCount: 0,
    totalPages: 1,
    hasPreviousPage: false,
    hasNextPage: false,
  };
}

// ---------------------------------------------------------------------------
// Auth APIs (`/api/auth/*`)
// ---------------------------------------------------------------------------

export const authAdminApi = {
  async login(email: string, password: string): Promise<AuthSession> {
    const res = await apiRequest<AuthSession>('/api/auth/login', {
      method: 'POST',
      authenticated: false,
      body: {
        email: email.trim(),
        password,
        deviceInfo: 'PetCareVN Admin Web Portal',
      },
    });
    if (!res.data) {
      throw new Error('Máy chủ không trả về thông tin phiên đăng nhập.');
    }
    return res.data;
  },

  async getMe(): Promise<UserProfile> {
    const res = await apiRequest<UserProfile>('/api/auth/me');
    if (!res.data) {
      throw new Error('Không tải được hồ sơ quản trị viên.');
    }
    return res.data;
  },

  async changePassword(payload: {
    currentPassword: string;
    newPassword: string;
    confirmNewPassword: string;
  }): Promise<string> {
    const res = await apiRequest<unknown>('/api/auth/change-password', {
      method: 'POST',
      body: payload,
    });
    return res.message || 'Đổi mật khẩu thành công.';
  },

  async forgotPassword(email: string): Promise<string> {
    const res = await apiRequest<unknown>('/api/auth/forgot-password', {
      method: 'POST',
      authenticated: false,
      body: { email: email.trim() },
    });
    return res.message || 'Đã gửi mã OTP tới email quản trị viên.';
  },

  async verifyOtp(email: string, otp: string): Promise<string> {
    const res = await apiRequest<unknown>('/api/auth/verify-otp', {
      method: 'POST',
      authenticated: false,
      body: { email: email.trim(), otp: otp.trim() },
    });
    return res.message || 'Xác thực OTP thành công.';
  },

  async resetPassword(payload: {
    email: string;
    otp: string;
    newPassword: string;
    confirmNewPassword: string;
  }): Promise<string> {
    const res = await apiRequest<unknown>('/api/auth/reset-password', {
      method: 'POST',
      authenticated: false,
      body: {
        email: payload.email.trim(),
        otp: payload.otp.trim(),
        newPassword: payload.newPassword,
        confirmNewPassword: payload.confirmNewPassword,
      },
    });
    return res.message || 'Đặt lại mật khẩu thành công.';
  },

  async logout(refreshToken: string, logoutAllDevices = false): Promise<void> {
    await apiRequest<unknown>('/api/auth/logout', {
      method: 'POST',
      body: { refreshToken, logoutAllDevices },
    });
  },
};

// ---------------------------------------------------------------------------
// Dynamic Catalog Admin APIs (`PetSpecies`, `PetBreeds`, `MedicalRecordTypes`)
// ---------------------------------------------------------------------------

export const catalogAdminApi = {
  async listSpecies(params?: {
    keyword?: string;
    status?: string;
    includeBreeds?: boolean;
  }): Promise<PetSpecies[]> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<unknown>(
      routes.speciesBase,
      '/api/pet-species',
      {
        query: {
          includeBreeds: params?.includeBreeds ?? true,
          status: params?.status,
        },
      },
    );
    const speciesItems = unwrapListOrPaged<PetSpecies>(res.data).items;

    if (params?.includeBreeds === false) {
      return speciesItems.map((sp) => ({
        ...sp,
        breeds: Array.isArray(sp.breeds) ? sp.breeds : [],
      }));
    }

    // Admin `GET /api/admin/pet-species` returns species summaries while
    // `GET /api/admin/pet-breeds` returns all Active + Inactive breeds.
    try {
      const allBreedsRes = await apiRequest<unknown>(routes.breedsBase);
      const allBreeds = unwrapListOrPaged<PetBreed>(allBreedsRes.data).items;
      return speciesItems.map((sp) => ({
        ...sp,
        breeds: allBreeds.filter((b) => b.speciesId === sp.id),
      }));
    } catch {
      return speciesItems.map((sp) => ({
        ...sp,
        breeds: Array.isArray(sp.breeds) ? sp.breeds : [],
      }));
    }
  },

  async createSpecies(payload: UpsertPetSpeciesPayload): Promise<PetSpecies> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<PetSpecies>(
      routes.speciesBase,
      '/api/pet-species',
      {
        method: 'POST',
        body: {
          code: payload.code,
          name: payload.name,
          iconUrl: payload.iconUrl,
          displayOrder: payload.displayOrder,
        },
      },
    );
    const created = res.data!;
    if (
      payload.status &&
      payload.status.toLowerCase() !== (created.status || 'Active').toLowerCase()
    ) {
      const updated = await this.updateSpeciesStatus(created.id, payload.status);
      if (updated) return updated;
    }
    return created;
  },

  async updateSpecies(
    id: string,
    payload: UpsertPetSpeciesPayload,
  ): Promise<PetSpecies> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<PetSpecies>(
      `${routes.speciesBase}/${id}`,
      `/api/pet-species/${id}`,
      {
        method: 'PUT',
        body: {
          code: payload.code,
          name: payload.name,
          iconUrl: payload.iconUrl,
          displayOrder: payload.displayOrder,
        },
      },
    );
    const updated = res.data!;
    if (
      payload.status &&
      payload.status.toLowerCase() !== (updated.status || 'Active').toLowerCase()
    ) {
      const statusUpdated = await this.updateSpeciesStatus(id, payload.status);
      if (statusUpdated) return statusUpdated;
    }
    return updated;
  },

  async updateSpeciesStatus(
    id: string,
    status: CatalogStatus,
  ): Promise<PetSpecies | undefined> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<PetSpecies>(
      `${routes.speciesBase}/${id}/status`,
      `/api/pet-species/${id}/status`,
      {
        method: 'PATCH',
        body: { status },
      },
    );
    return res.data;
  },

  async deleteSpecies(id: string): Promise<void> {
    const routes = getStoredRouteConfig();
    await apiRequestWithFallback<unknown>(
      `${routes.speciesBase}/${id}`,
      `/api/pet-species/${id}`,
      { method: 'DELETE' },
    );
  },

  // --- PetBreeds (1 Species -> N Breeds) ---

  async listBreedsBySpecies(
    speciesId: string,
    params?: { keyword?: string; status?: string },
  ): Promise<PetBreed[]> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<unknown>(
      routes.breedsBase,
      `/api/pet-species/${speciesId}/breeds`,
      {
        query: {
          speciesId,
          keyword: params?.keyword,
          status: params?.status,
        },
      },
    );
    return unwrapListOrPaged<PetBreed>(res.data).items;
  },

  async createBreed(payload: UpsertPetBreedPayload): Promise<PetBreed> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<PetBreed>(
      routes.breedsBase,
      `/api/pet-species/${payload.speciesId}/breeds`,
      {
        method: 'POST',
        body: {
          speciesId: payload.speciesId,
          name: payload.name,
          displayOrder: payload.displayOrder,
        },
      },
    );
    const created = res.data!;
    if (
      payload.status &&
      payload.status.toLowerCase() !== (created.status || 'Active').toLowerCase()
    ) {
      const updated = await this.updateBreedStatus(
        created.id,
        payload.speciesId,
        payload.status,
      );
      if (updated) return updated;
    }
    return created;
  },

  async updateBreed(
    breedId: string,
    payload: UpsertPetBreedPayload,
  ): Promise<PetBreed> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<PetBreed>(
      `${routes.breedsBase}/${breedId}`,
      `/api/pet-species/${payload.speciesId}/breeds/${breedId}`,
      {
        method: 'PUT',
        body: {
          speciesId: payload.speciesId,
          name: payload.name,
          displayOrder: payload.displayOrder,
        },
      },
    );
    const updated = res.data!;
    if (
      payload.status &&
      payload.status.toLowerCase() !== (updated.status || 'Active').toLowerCase()
    ) {
      const statusUpdated = await this.updateBreedStatus(
        breedId,
        payload.speciesId,
        payload.status,
      );
      if (statusUpdated) return statusUpdated;
    }
    return updated;
  },

  async updateBreedStatus(
    breedId: string,
    speciesId: string,
    status: CatalogStatus,
  ): Promise<PetBreed | undefined> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<PetBreed>(
      `${routes.breedsBase}/${breedId}/status`,
      `/api/pet-species/${speciesId}/breeds/${breedId}/status`,
      {
        method: 'PATCH',
        body: { status },
      },
    );
    return res.data;
  },

  async deleteBreed(breedId: string, speciesId: string): Promise<void> {
    const routes = getStoredRouteConfig();
    await apiRequestWithFallback<unknown>(
      `${routes.breedsBase}/${breedId}`,
      `/api/pet-species/${speciesId}/breeds/${breedId}`,
      { method: 'DELETE' },
    );
  },

  // --- MedicalRecordTypes ---

  async listMedicalRecordTypes(params?: {
    keyword?: string;
    status?: string;
  }): Promise<MedicalRecordType[]> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<unknown>(
      routes.recordTypesBase,
      '/api/medical-record-types',
      {
        query: {
          includeInactive: true,
          keyword: params?.keyword,
          status: params?.status,
        },
      },
    );
    return unwrapListOrPaged<MedicalRecordType>(res.data).items;
  },

  async createMedicalRecordType(
    payload: UpsertMedicalRecordTypePayload,
  ): Promise<MedicalRecordType> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<MedicalRecordType>(
      routes.recordTypesBase,
      '/api/medical-record-types',
      {
        method: 'POST',
        body: {
          code: payload.code,
          name: payload.name,
          iconUrl: payload.iconUrl,
          colorHex: payload.colorHex,
          displayOrder: payload.displayOrder,
        },
      },
    );
    const created = res.data!;
    if (
      payload.status &&
      payload.status.toLowerCase() !== (created.status || 'Active').toLowerCase()
    ) {
      const updated = await this.updateMedicalRecordTypeStatus(
        created.id,
        payload.status,
      );
      if (updated) return updated;
    }
    return created;
  },

  async updateMedicalRecordType(
    id: string,
    payload: UpsertMedicalRecordTypePayload,
  ): Promise<MedicalRecordType> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<MedicalRecordType>(
      `${routes.recordTypesBase}/${id}`,
      `/api/medical-record-types/${id}`,
      {
        method: 'PUT',
        body: {
          code: payload.code,
          name: payload.name,
          iconUrl: payload.iconUrl,
          colorHex: payload.colorHex,
          displayOrder: payload.displayOrder,
        },
      },
    );
    const updated = res.data!;
    if (
      payload.status &&
      payload.status.toLowerCase() !== (updated.status || 'Active').toLowerCase()
    ) {
      const statusUpdated = await this.updateMedicalRecordTypeStatus(
        id,
        payload.status,
      );
      if (statusUpdated) return statusUpdated;
    }
    return updated;
  },

  async updateMedicalRecordTypeStatus(
    id: string,
    status: CatalogStatus,
  ): Promise<MedicalRecordType | undefined> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<MedicalRecordType>(
      `${routes.recordTypesBase}/${id}/status`,
      `/api/medical-record-types/${id}/status`,
      {
        method: 'PATCH',
        body: { status },
      },
    );
    return res.data;
  },

  async deleteMedicalRecordType(id: string): Promise<void> {
    const routes = getStoredRouteConfig();
    await apiRequestWithFallback<unknown>(
      `${routes.recordTypesBase}/${id}`,
      `/api/medical-record-types/${id}`,
      { method: 'DELETE' },
    );
  },
};

// ---------------------------------------------------------------------------
// Admin Users Management APIs (`/api/admin/users`)
// ---------------------------------------------------------------------------

export const usersAdminApi = {
  async listUsers(params?: {
    keyword?: string;
    role?: string;
    isActive?: boolean;
    page?: number;
    pageSize?: number;
  }): Promise<PagedResponse<UserProfile>> {
    const routes = getStoredRouteConfig();
    const res = await apiRequestWithFallback<unknown>(
      routes.usersBase,
      '/api/users',
      {
        query: {
          keyword: params?.keyword,
          role: params?.role,
          isActive: params?.isActive,
          page: params?.page ?? 1,
          pageSize: params?.pageSize ?? 20,
        },
      },
    );
    return unwrapListOrPaged<UserProfile>(res.data);
  },

  async updateUserStatus(id: string, isActive: boolean): Promise<void> {
    const routes = getStoredRouteConfig();
    await apiRequestWithFallback<unknown>(
      `${routes.usersBase}/${id}/status`,
      `/api/users/${id}/status`,
      {
        method: 'PATCH',
        body: { isActive, status: isActive ? 'Active' : 'Inactive' },
      },
    );
  },

  async updateUserRole(id: string, role: string): Promise<void> {
    const routes = getStoredRouteConfig();
    await apiRequestWithFallback<unknown>(
      `${routes.usersBase}/${id}/role`,
      `/api/users/${id}/role`,
      {
        method: 'PATCH',
        body: { role },
      },
    );
  },
};

// ---------------------------------------------------------------------------
// Admin OCR Configuration & Thresholds APIs (`/api/admin/ocr-configurations`)
// ---------------------------------------------------------------------------

export const ocrConfigAdminApi = {
  async list(): Promise<OcrConfiguration[]> {
    const res = await apiRequest<OcrConfiguration[]>(
      '/api/admin/ocr-configurations',
    );
    return Array.isArray(res.data) ? res.data : [];
  },

  async create(
    payload: UpsertOcrConfigurationPayload,
  ): Promise<OcrConfiguration> {
    const res = await apiRequest<OcrConfiguration>(
      '/api/admin/ocr-configurations',
      {
        method: 'POST',
        body: payload,
      },
    );
    return res.data!;
  },

  async update(
    id: string,
    payload: UpsertOcrConfigurationPayload,
  ): Promise<OcrConfiguration> {
    const res = await apiRequest<OcrConfiguration>(
      `/api/admin/ocr-configurations/${id}`,
      {
        method: 'PUT',
        body: payload,
      },
    );
    return res.data!;
  },

  async activate(id: string): Promise<OcrConfiguration> {
    const res = await apiRequest<OcrConfiguration>(
      `/api/admin/ocr-configurations/${id}/activate`,
      {
        method: 'PATCH',
      },
    );
    return res.data!;
  },

  async delete(id: string): Promise<void> {
    await apiRequest<unknown>(`/api/admin/ocr-configurations/${id}`, {
      method: 'DELETE',
    });
  },
};

// ---------------------------------------------------------------------------
// Admin OCR Document Categories APIs (`/api/admin/ocr-document-categories`)
// ---------------------------------------------------------------------------

export const ocrDocCategoriesAdminApi = {
  async list(): Promise<OcrDocumentCategory[]> {
    const res = await apiRequest<OcrDocumentCategory[]>(
      '/api/admin/ocr-document-categories',
    );
    return Array.isArray(res.data) ? res.data : [];
  },

  async create(
    payload: UpsertOcrDocumentCategoryPayload,
  ): Promise<OcrDocumentCategory> {
    const res = await apiRequest<OcrDocumentCategory>(
      '/api/admin/ocr-document-categories',
      {
        method: 'POST',
        body: payload,
      },
    );
    return res.data!;
  },

  async update(
    id: string,
    payload: UpsertOcrDocumentCategoryPayload,
  ): Promise<OcrDocumentCategory> {
    const res = await apiRequest<OcrDocumentCategory>(
      `/api/admin/ocr-document-categories/${id}`,
      {
        method: 'PUT',
        body: payload,
      },
    );
    return res.data!;
  },

  async toggleActive(id: string): Promise<OcrDocumentCategory> {
    const res = await apiRequest<OcrDocumentCategory>(
      `/api/admin/ocr-document-categories/${id}/toggle-active`,
      {
        method: 'PATCH',
      },
    );
    return res.data!;
  },

  async toggleAllowed(id: string): Promise<OcrDocumentCategory> {
    const res = await apiRequest<OcrDocumentCategory>(
      `/api/admin/ocr-document-categories/${id}/toggle-allowed`,
      {
        method: 'PATCH',
      },
    );
    return res.data!;
  },

  async delete(id: string): Promise<void> {
    await apiRequest<unknown>(`/api/admin/ocr-document-categories/${id}`, {
      method: 'DELETE',
    });
  },
};
