import { useState, type FormEvent } from 'react';
import {
  CheckCircle2,
  Compass,
  KeyRound,
  LogOut,
  RefreshCw,
  Server,
  UserCheck,
} from 'lucide-react';
import { authAdminApi } from '../api/adminService';
import {
  ApiError,
  DEFAULT_ROUTE_CONFIG,
  getStoredRouteConfig,
  inspectBackendSwagger,
  setStoredRouteConfig,
} from '../api/client';
import { useToast } from '../components/ToastProvider';
import { useAdminAuth } from '../context/AuthContext';
import type { AdminRouteConfig, SwaggerOperationSummary } from '../types/api';

export function SettingsApiPage() {
  const auth = useAdminAuth();
  const toast = useToast();

  // API Server & Route prefixes
  const [urlDraft, setUrlDraft] = useState(auth.baseUrl);
  const [routes, setRoutes] = useState<AdminRouteConfig>(() =>
    getStoredRouteConfig(),
  );
  const [swaggerOps, setSwaggerOps] = useState<SwaggerOperationSummary[]>([]);
  const [swaggerTitle, setSwaggerTitle] = useState<string | null>(null);
  const [probing, setProbing] = useState(false);

  // Change Password Form
  const [currentPassword, setCurrentPassword] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmNewPassword, setConfirmNewPassword] = useState('');
  const [changingPwd, setChangingPwd] = useState(false);

  const handleSaveApiConfig = (e: FormEvent) => {
    e.preventDefault();
    const normalized = auth.updateServerUrl(urlDraft);
    setUrlDraft(normalized);
    setStoredRouteConfig(routes);
    toast.notifySuccess(`Đã lưu cấu hình kết nối máy chủ: ${normalized}`);
  };

  const handleSyncSwagger = async () => {
    const normalized = auth.updateServerUrl(urlDraft);
    setUrlDraft(normalized);
    setProbing(true);
    try {
      const result = await inspectBackendSwagger(normalized);
      setRoutes(result.detectedRoutes);
      setSwaggerOps(result.operations);
      setSwaggerTitle(`${result.title} (${result.version})`);
      toast.notifySuccess(
        `Đã đồng bộ ${result.operations.length} endpoints từ Swagger!`,
      );
    } catch (err) {
      toast.notifyError(
        err instanceof Error
          ? err.message
          : 'Chưa kết nối được Swagger Backend.',
      );
    } finally {
      setProbing(false);
    }
  };

  const handleResetDefaultRoutes = () => {
    setRoutes(DEFAULT_ROUTE_CONFIG);
    setStoredRouteConfig(DEFAULT_ROUTE_CONFIG);
    toast.notifySuccess('Đã khôi phục đường dẫn API mặc định.');
  };

  const handleChangePassword = async (e: FormEvent) => {
    e.preventDefault();
    setChangingPwd(true);
    try {
      const msg = await authAdminApi.changePassword({
        currentPassword,
        newPassword,
        confirmNewPassword,
      });
      toast.notifySuccess(msg);
      setCurrentPassword('');
      setNewPassword('');
      setConfirmNewPassword('');
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể đổi mật khẩu.',
      );
    } finally {
      setChangingPwd(false);
    }
  };

  const handleSyncProfile = async () => {
    try {
      await auth.refreshProfile();
      toast.notifySuccess('Đã đồng bộ hồ sơ Admin từ /api/auth/me.');
    } catch (err) {
      toast.notifyError(
        err instanceof Error ? err.message : 'Không thể đồng bộ hồ sơ.',
      );
    }
  };

  return (
    <div>
      <div style={{ marginBottom: 22 }}>
        <h1 style={{ margin: '0 0 4px', fontSize: 24 }}>
          Tài khoản Admin & Kết nối Máy chủ API
        </h1>
        <p style={{ margin: 0, fontSize: 13.5, color: 'var(--text-muted)' }}>
          Cấu hình địa chỉ Backend PetCareVN_BE, tự động quét Swagger và bảo mật
          tài khoản Quản trị viên.
        </p>
      </div>

      <div
        style={{
          display: 'grid',
          gridTemplateColumns: '1.2fr 1fr',
          gap: 20,
          alignItems: 'start',
        }}
      >
        {/* Left: API Server & Swagger Auto-Discovery */}
        <div className="card card-pad">
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: 10,
              marginBottom: 16,
            }}
          >
            <Server size={20} color="var(--primary)" />
            <h3 style={{ margin: 0, fontSize: 17 }}>
              Kết nối PetCareVN_BE & Đường dẫn Admin API
            </h3>
          </div>

          <form onSubmit={handleSaveApiConfig}>
            <div className="field">
              <label>Backend Base URL</label>
              <div style={{ display: 'flex', gap: 8 }}>
                <input
                  type="url"
                  className="input mono"
                  value={urlDraft}
                  onChange={(e) => setUrlDraft(e.target.value)}
                  placeholder="http://localhost:5050"
                  required
                />
                <button
                  type="button"
                  className="btn btn-outline"
                  onClick={handleSyncSwagger}
                  disabled={probing}
                >
                  <Compass size={15} />
                  {probing ? 'Đang quét...' : 'Quét Swagger'}
                </button>
              </div>
            </div>

            <div
              style={{
                display: 'grid',
                gridTemplateColumns: '1fr 1fr',
                gap: 12,
              }}
            >
              <div className="field">
                <label>Prefix API Loài (PetSpecies)</label>
                <input
                  type="text"
                  className="input mono"
                  value={routes.speciesBase}
                  onChange={(e) =>
                    setRoutes({ ...routes, speciesBase: e.target.value })
                  }
                />
              </div>
              <div className="field">
                <label>Prefix API Giống (PetBreeds)</label>
                <input
                  type="text"
                  className="input mono"
                  value={routes.breedsBase}
                  onChange={(e) =>
                    setRoutes({ ...routes, breedsBase: e.target.value })
                  }
                />
              </div>
              <div className="field">
                <label>Prefix API Loại mốc y tế</label>
                <input
                  type="text"
                  className="input mono"
                  value={routes.recordTypesBase}
                  onChange={(e) =>
                    setRoutes({ ...routes, recordTypesBase: e.target.value })
                  }
                />
              </div>
              <div className="field">
                <label>Prefix API Người dùng (Users)</label>
                <input
                  type="text"
                  className="input mono"
                  value={routes.usersBase}
                  onChange={(e) =>
                    setRoutes({ ...routes, usersBase: e.target.value })
                  }
                />
              </div>
            </div>

            <div style={{ fontSize: 12.5, color: 'var(--text-muted)', marginBottom: 14 }}>
              Ghi chú: Hệ thống có cơ chế tự động fallback thông minh từ{' '}
              <code className="mono">/api/admin/...</code> sang{' '}
              <code className="mono">/api/...</code> nếu Backend đặt{' '}
              <code className="mono">[Authorize(Roles = "Admin")]</code> chung trên
              controller.
            </div>

            <div style={{ display: 'flex', gap: 10 }}>
              <button type="submit" className="btn btn-primary">
                Lưu cấu hình API
              </button>
              <button
                type="button"
                className="btn btn-outline"
                onClick={handleResetDefaultRoutes}
              >
                Khôi phục mặc định
              </button>
            </div>
          </form>

          {swaggerTitle && (
            <div style={{ marginTop: 22 }}>
              <div className="alert alert-success">
                <CheckCircle2 size={18} />
                <span>
                  Đã kết nối <strong>{swaggerTitle}</strong> ({swaggerOps.length}{' '}
                  endpoints tìm thấy)
                </span>
              </div>
              <div
                style={{
                  maxHeight: 260,
                  overflowY: 'auto',
                  border: '1px solid var(--border)',
                  borderRadius: 10,
                }}
              >
                <table className="data-table">
                  <thead>
                    <tr>
                      <th>Method</th>
                      <th>Endpoint Path</th>
                      <th>Controller</th>
                    </tr>
                  </thead>
                  <tbody>
                    {swaggerOps.map((op, i) => (
                      <tr key={`${op.method}_${op.path}_${i}`}>
                        <td>
                          <span className="badge badge-admin mono">
                            {op.method}
                          </span>
                        </td>
                        <td className="mono" style={{ fontSize: 12.5 }}>
                          {op.path}
                        </td>
                        <td style={{ fontSize: 12.5 }}>{op.tag}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          )}
        </div>

        {/* Right: Admin Profile & Password */}
        <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
          <div className="card card-pad">
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                marginBottom: 14,
              }}
            >
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <UserCheck size={20} color="var(--primary)" />
                <h3 style={{ margin: 0, fontSize: 17 }}>
                  Hồ sơ Quản trị viên
                </h3>
              </div>
              <button
                type="button"
                className="btn btn-outline"
                style={{ padding: '6px 10px', fontSize: 12.5 }}
                onClick={handleSyncProfile}
              >
                <RefreshCw size={13} /> Đồng bộ /me
              </button>
            </div>

            <div
              style={{
                display: 'flex',
                flexDirection: 'column',
                gap: 8,
                fontSize: 14,
              }}
            >
              <div>
                <strong>Họ tên:</strong> {auth.adminUser?.fullName}
              </div>
              <div>
                <strong>Email:</strong>{' '}
                <span className="mono">{auth.adminUser?.email}</span>
              </div>
              <div>
                <strong>Số điện thoại:</strong>{' '}
                {auth.adminUser?.phoneNumber || 'Chưa cập nhật'}
              </div>
              <div>
                <strong>Vai trò:</strong>{' '}
                <span className="badge badge-admin">{auth.adminUser?.role}</span>
              </div>
            </div>

            <div style={{ display: 'flex', gap: 10, marginTop: 18 }}>
              <button
                type="button"
                className="btn btn-danger"
                onClick={() => auth.logout(false)}
              >
                <LogOut size={15} /> Đăng xuất trình duyệt này
              </button>
              <button
                type="button"
                className="btn btn-outline"
                onClick={() => auth.logout(true)}
              >
                Đăng xuất mọi thiết bị
              </button>
            </div>
          </div>

          <div className="card card-pad">
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: 10,
                marginBottom: 14,
              }}
            >
              <KeyRound size={20} color="var(--primary)" />
              <h3 style={{ margin: 0, fontSize: 17 }}>Đổi mật khẩu Admin</h3>
            </div>

            <form onSubmit={handleChangePassword}>
              <div className="field">
                <label>Mật khẩu hiện tại</label>
                <input
                  type="password"
                  className="input"
                  value={currentPassword}
                  onChange={(e) => setCurrentPassword(e.target.value)}
                  required
                />
              </div>
              <div className="field">
                <label>Mật khẩu mới</label>
                <input
                  type="password"
                  className="input"
                  value={newPassword}
                  onChange={(e) => setNewPassword(e.target.value)}
                  required
                />
              </div>
              <div className="field">
                <label>Xác nhận mật khẩu mới</label>
                <input
                  type="password"
                  className="input"
                  value={confirmNewPassword}
                  onChange={(e) => setConfirmNewPassword(e.target.value)}
                  required
                />
              </div>
              <button
                type="submit"
                className="btn btn-primary"
                disabled={changingPwd}
              >
                {changingPwd ? 'Đang cập nhật...' : 'Cập nhật mật khẩu'}
              </button>
            </form>
          </div>
        </div>
      </div>
    </div>
  );
}
