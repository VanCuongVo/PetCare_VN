import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from 'react';
import { authAdminApi } from '../api/adminService';
import {
  ApiError,
  getStoredBaseUrl,
  getStoredSession,
  inspectBackendSwagger,
  registerOnSessionLost,
  setStoredBaseUrl,
  setStoredSession,
} from '../api/client';
import type { AuthSession, UserProfile } from '../types/api';

interface AuthContextValue {
  session: AuthSession | null;
  adminUser: UserProfile | null;
  isAuthenticated: boolean;
  baseUrl: string;
  isLoading: boolean;
  error: string | null;
  fieldErrors: Record<string, string[]>;
  updateServerUrl: (url: string) => string;
  clearError: () => void;
  loginAsAdmin: (email: string, password: string) => Promise<boolean>;
  refreshProfile: () => Promise<void>;
  logout: (logoutAllDevices?: boolean) => Promise<void>;
}

const AuthContext = createContext<AuthContextValue | null>(null);

function isAdminRole(role?: string | null): boolean {
  if (!role) return false;
  const normalized = role.trim().toLowerCase();
  return normalized === 'admin' || normalized === 'superadmin' || normalized === 'administrator';
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<AuthSession | null>(() => {
    const stored = getStoredSession();
    if (stored && !isAdminRole(stored.user?.role)) {
      setStoredSession(null);
      return null;
    }
    return stored;
  });
  const [baseUrl, setBaseUrl] = useState<string>(() => getStoredBaseUrl());
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [fieldErrors, setFieldErrors] = useState<Record<string, string[]>>({});

  useEffect(() => {
    registerOnSessionLost(() => {
      setSession(null);
      setError('Phiên đăng nhập Quản trị viên đã hết hạn. Vui lòng đăng nhập lại.');
    });
  }, []);

  const updateServerUrl = useCallback((url: string) => {
    const normalized = setStoredBaseUrl(url);
    setBaseUrl(normalized);
    return normalized;
  }, []);

  const clearError = useCallback(() => {
    setError(null);
    setFieldErrors({});
  }, []);

  const loginAsAdmin = useCallback(async (email: string, password: string) => {
    setIsLoading(true);
    setError(null);
    setFieldErrors({});
    try {
      // Best-effort Swagger route auto-discovery in background when BE is online
      inspectBackendSwagger().catch(() => undefined);

      const authSession = await authAdminApi.login(email, password);
      if (!isAdminRole(authSession.user?.role)) {
        // Immediately revoke non-admin session so regular users cannot enter Admin Web
        try {
          setStoredSession(authSession);
          await authAdminApi.logout(authSession.refreshToken, false);
        } catch {
          // Ignore logout network error
        }
        setStoredSession(null);
        setSession(null);
        setError(
          `Truy cập bị từ chối: Tài khoản "${authSession.user?.email}" có vai trò "${authSession.user?.role}", không phải Quản trị viên (Admin).`,
        );
        return false;
      }

      setStoredSession(authSession);
      setSession(authSession);
      return true;
    } catch (err) {
      if (err instanceof ApiError) {
        setError(err.message);
        setFieldErrors(err.fieldErrors);
      } else if (err instanceof Error) {
        setError(err.message);
      } else {
        setError('Đăng nhập thất bại. Vui lòng kiểm tra kết nối máy chủ.');
      }
      return false;
    } finally {
      setIsLoading(false);
    }
  }, []);

  const refreshProfile = useCallback(async () => {
    if (!session) return;
    const me = await authAdminApi.getMe();
    if (!isAdminRole(me.role)) {
      setStoredSession(null);
      setSession(null);
      setError('Quyền Quản trị viên của tài khoản đã bị thu hồi.');
      return;
    }
    const updated: AuthSession = { ...session, user: me };
    setStoredSession(updated);
    setSession(updated);
  }, [session]);

  const logout = useCallback(
    async (logoutAllDevices = false) => {
      setIsLoading(true);
      try {
        if (session?.refreshToken) {
          await authAdminApi.logout(session.refreshToken, logoutAllDevices);
        }
      } catch {
        // Always clear local session even if server is unreachable
      } finally {
        setStoredSession(null);
        setSession(null);
        setIsLoading(false);
      }
    },
    [session],
  );

  const value = useMemo<AuthContextValue>(
    () => ({
      session,
      adminUser: session?.user ?? null,
      isAuthenticated: Boolean(session && isAdminRole(session.user?.role)),
      baseUrl,
      isLoading,
      error,
      fieldErrors,
      updateServerUrl,
      clearError,
      loginAsAdmin,
      refreshProfile,
      logout,
    }),
    [
      session,
      baseUrl,
      isLoading,
      error,
      fieldErrors,
      updateServerUrl,
      clearError,
      loginAsAdmin,
      refreshProfile,
      logout,
    ],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAdminAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAdminAuth must be used inside AuthProvider');
  }
  return ctx;
}
