import type {
  AdminRouteConfig,
  ApiResponse,
  AuthSession,
  SwaggerOperationSummary,
} from '../types/api';

const STORAGE_BASE_URL = 'petcarevn_admin_base_url';
const STORAGE_SESSION = 'petcarevn_admin_session';
const STORAGE_ROUTES = 'petcarevn_admin_routes';

export const DEFAULT_BASE_URL =
  (import.meta.env.VITE_API_BASE_URL as string | undefined)?.trim() ||
  'http://localhost:5050';

export const DEFAULT_ROUTE_CONFIG: AdminRouteConfig = {
  speciesBase: '/api/admin/pet-species',
  breedsBase: '/api/admin/pet-breeds',
  recordTypesBase: '/api/admin/medical-record-types',
  usersBase: '/api/admin/users',
};

export class ApiError extends Error {
  statusCode: number;
  errorCode?: string | null;
  fieldErrors: Record<string, string[]>;

  constructor(
    message: string,
    statusCode = 0,
    errorCode?: string | null,
    fieldErrors: Record<string, string[]> = {},
  ) {
    super(message);
    this.name = 'ApiError';
    this.statusCode = statusCode;
    this.errorCode = errorCode;
    this.fieldErrors = fieldErrors;
  }

  firstError(field: string): string | undefined {
    const key = field.toLowerCase();
    const match = Object.entries(this.fieldErrors).find(
      ([k]) => k.toLowerCase() === key,
    );
    return match?.[1]?.[0];
  }
}

export function normalizeBaseUrl(raw: string): string {
  const trimmed = raw.trim();
  if (!trimmed) return DEFAULT_BASE_URL;
  return trimmed.endsWith('/') ? trimmed.slice(0, -1) : trimmed;
}

export function getStoredBaseUrl(): string {
  return normalizeBaseUrl(localStorage.getItem(STORAGE_BASE_URL) || DEFAULT_BASE_URL);
}

export function setStoredBaseUrl(url: string): string {
  const normalized = normalizeBaseUrl(url);
  localStorage.setItem(STORAGE_BASE_URL, normalized);
  return normalized;
}

export function getStoredRouteConfig(): AdminRouteConfig {
  try {
    const raw = localStorage.getItem(STORAGE_ROUTES);
    if (!raw) return DEFAULT_ROUTE_CONFIG;
    const parsed = JSON.parse(raw) as Partial<AdminRouteConfig>;
    return {
      speciesBase: parsed.speciesBase || DEFAULT_ROUTE_CONFIG.speciesBase,
      breedsBase: parsed.breedsBase || DEFAULT_ROUTE_CONFIG.breedsBase,
      recordTypesBase:
        parsed.recordTypesBase || DEFAULT_ROUTE_CONFIG.recordTypesBase,
      usersBase: parsed.usersBase || DEFAULT_ROUTE_CONFIG.usersBase,
    };
  } catch {
    return DEFAULT_ROUTE_CONFIG;
  }
}

export function setStoredRouteConfig(config: AdminRouteConfig): void {
  localStorage.setItem(STORAGE_ROUTES, JSON.stringify(config));
}

export function getStoredSession(): AuthSession | null {
  try {
    const raw = localStorage.getItem(STORAGE_SESSION);
    if (!raw) return null;
    return JSON.parse(raw) as AuthSession;
  } catch {
    return null;
  }
}

export function setStoredSession(session: AuthSession | null): void {
  if (!session) {
    localStorage.removeItem(STORAGE_SESSION);
  } else {
    localStorage.setItem(STORAGE_SESSION, JSON.stringify(session));
  }
}

function buildUrl(
  path: string,
  query?: Record<string, string | number | boolean | undefined | null>,
): string {
  const base = getStoredBaseUrl();
  const normalizedPath = path.startsWith('/') ? path : `/${path}`;
  const url = new URL(`${base}${normalizedPath}`);
  if (query) {
    for (const [k, v] of Object.entries(query)) {
      if (v !== undefined && v !== null && `${v}`.trim() !== '') {
        url.searchParams.set(k, `${v}`);
      }
    }
  }
  return url.toString();
}

async function parseEnvelope<T>(res: Response): Promise<ApiResponse<T>> {
  const text = await res.text();
  let json: Partial<ApiResponse<T>> | null = null;

  if (text) {
    try {
      json = JSON.parse(text) as Partial<ApiResponse<T>>;
    } catch {
      json = null;
    }
  }

  if (json && typeof json === 'object' && ('success' in json || 'data' in json || 'message' in json)) {
    const normalizedErrors: Record<string, string[]> = {};
    if (json.errors && typeof json.errors === 'object') {
      for (const [k, val] of Object.entries(json.errors)) {
        normalizedErrors[k.toLowerCase()] = Array.isArray(val)
          ? val.map(String)
          : [String(val)];
      }
    }

    const ok = res.ok && json.success !== false;
    if (ok) {
      return {
        success: true,
        statusCode: json.statusCode ?? res.status,
        message: json.message ?? 'Thành công',
        data: json.data as T,
        timestamp: json.timestamp,
      };
    }

    throw new ApiError(
      json.message || `Yêu cầu thất bại (HTTP ${res.status}).`,
      json.statusCode ?? res.status,
      json.errorCode,
      normalizedErrors,
    );
  }

  if (res.ok) {
    return {
      success: true,
      statusCode: res.status,
      message: 'Thành công',
      data: (json as T) ?? undefined,
    };
  }

  throw new ApiError(
    `Máy chủ phản hồi lỗi (HTTP ${res.status}).`,
    res.status,
  );
}

let refreshPromise: Promise<AuthSession | null> | null = null;
let onSessionLostCallback: (() => void) | null = null;

export function registerOnSessionLost(cb: () => void): void {
  onSessionLostCallback = cb;
}

async function tryRefreshSession(): Promise<AuthSession | null> {
  const current = getStoredSession();
  if (!current?.refreshToken) return null;

  if (refreshPromise) return refreshPromise;

  refreshPromise = (async () => {
    try {
      const res = await fetch(buildUrl('/api/auth/refresh-token'), {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Accept: 'application/json',
        },
        body: JSON.stringify({
          refreshToken: current.refreshToken,
          deviceInfo: 'PetCareVN Admin Web Portal',
        }),
      });
      const parsed = await parseEnvelope<AuthSession>(res);
      if (parsed.data) {
        setStoredSession(parsed.data);
        return parsed.data;
      }
      setStoredSession(null);
      onSessionLostCallback?.();
      return null;
    } catch {
      setStoredSession(null);
      onSessionLostCallback?.();
      return null;
    } finally {
      refreshPromise = null;
    }
  })();

  return refreshPromise;
}

export interface RequestOptions {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';
  query?: Record<string, string | number | boolean | undefined | null>;
  body?: unknown;
  authenticated?: boolean;
}

export async function apiRequest<T>(
  path: string,
  options: RequestOptions = {},
): Promise<ApiResponse<T>> {
  const { method = 'GET', query, body, authenticated = true } = options;
  let session = getStoredSession();

  if (authenticated && session?.accessTokenExpiresAt) {
    const expiresMs = Date.parse(session.accessTokenExpiresAt);
    if (!Number.isNaN(expiresMs) && Date.now() > expiresMs - 30_000) {
      session = await tryRefreshSession();
    }
  }

  const execute = async (token?: string): Promise<Response> => {
    const headers: Record<string, string> = {
      Accept: 'application/json',
    };
    if (body !== undefined) {
      headers['Content-Type'] = 'application/json; charset=utf-8';
    }
    if (authenticated && token) {
      headers.Authorization = `Bearer ${token}`;
    }

    try {
      return await fetch(buildUrl(path, query), {
        method,
        headers,
        body: body !== undefined ? JSON.stringify(body) : undefined,
      });
    } catch {
      throw new ApiError(
        `Không thể kết nối tới máy chủ (${getStoredBaseUrl()}). Hãy bật PetCareVN_BE hoặc kiểm tra cấu hình CORS & URL API.`,
        0,
      );
    }
  };

  let res = await execute(session?.accessToken);

  if (authenticated && res.status === 401 && session?.refreshToken) {
    const refreshed = await tryRefreshSession();
    if (refreshed?.accessToken) {
      res = await execute(refreshed.accessToken);
    }
  }

  return parseEnvelope<T>(res);
}

/**
 * Tries the primary Admin route first; if the backend mounted the Admin action
 * directly on the domain controller (returning HTTP 404 on `/api/admin/...`),
 * automatically falls back to the secondary path.
 */
export async function apiRequestWithFallback<T>(
  primaryPath: string,
  fallbackPath: string,
  options: RequestOptions = {},
): Promise<ApiResponse<T>> {
  try {
    return await apiRequest<T>(primaryPath, options);
  } catch (err) {
    if (
      err instanceof ApiError &&
      err.statusCode === 404 &&
      fallbackPath !== primaryPath
    ) {
      return apiRequest<T>(fallbackPath, options);
    }
    throw err;
  }
}

/**
 * Fetches `/swagger/v1/swagger.json` from the configured Backend URL to inspect
 * live health and automatically align Admin route prefixes.
 */
export async function inspectBackendSwagger(baseUrl?: string): Promise<{
  title: string;
  version: string;
  operations: SwaggerOperationSummary[];
  detectedRoutes: AdminRouteConfig;
}> {
  const targetBase = normalizeBaseUrl(baseUrl || getStoredBaseUrl());
  let res: Response;
  try {
    res = await fetch(`${targetBase}/swagger/v1/swagger.json`, {
      headers: { Accept: 'application/json' },
    });
  } catch {
    throw new ApiError(
      `Không thể kết nối tới ${targetBase}/swagger/v1/swagger.json. Hãy kiểm tra Backend đã chạy và mở CORS cho cổng Web Admin.`,
      0,
    );
  }

  if (!res.ok) {
    throw new ApiError(
      `Swagger endpoint trả về HTTP ${res.status} tại ${targetBase}.`,
      res.status,
    );
  }

  const spec = (await res.json()) as {
    info?: { title?: string; version?: string };
    paths?: Record<
      string,
      Record<string, { tags?: string[]; summary?: string }>
    >;
  };

  const operations: SwaggerOperationSummary[] = [];
  const paths = Object.keys(spec.paths || {});

  for (const [pathKey, methodsObj] of Object.entries(spec.paths || {})) {
    for (const [method, meta] of Object.entries(methodsObj || {})) {
      if (['get', 'post', 'put', 'patch', 'delete'].includes(method.toLowerCase())) {
        operations.push({
          method: method.toUpperCase(),
          path: pathKey,
          tag: meta?.tags?.[0] || 'API',
          summary: meta?.summary,
        });
      }
    }
  }

  const current = getStoredRouteConfig();
  const findBestBase = (adminCandidate: string, publicCandidate: string, fallback: string) => {
    const lowerPaths = paths.map((p) => p.toLowerCase());
    if (lowerPaths.some((p) => p.startsWith(adminCandidate.toLowerCase()))) {
      return adminCandidate;
    }
    if (lowerPaths.some((p) => p.startsWith(publicCandidate.toLowerCase()))) {
      return publicCandidate;
    }
    return fallback;
  };

  const detectedRoutes: AdminRouteConfig = {
    speciesBase: findBestBase(
      '/api/admin/pet-species',
      '/api/pet-species',
      current.speciesBase,
    ),
    breedsBase: findBestBase(
      '/api/admin/pet-breeds',
      '/api/pet-breeds',
      current.breedsBase,
    ),
    recordTypesBase: findBestBase(
      '/api/admin/medical-record-types',
      '/api/medical-record-types',
      current.recordTypesBase,
    ),
    usersBase: findBestBase(
      '/api/admin/users',
      '/api/users',
      current.usersBase,
    ),
  };

  setStoredRouteConfig(detectedRoutes);

  return {
    title: spec.info?.title || 'PetCareVN_BE API',
    version: spec.info?.version || 'v1',
    operations,
    detectedRoutes,
  };
}
