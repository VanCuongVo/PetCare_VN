import { useState, type FormEvent } from 'react';
import {
  AlertCircle,
  CheckCircle2,
  Eye,
  EyeOff,
  KeyRound,
  Lock,
  Mail,
  Server,
  ShieldCheck,
  X,
} from 'lucide-react';
import { authAdminApi } from '../api/adminService';
import { ApiError, inspectBackendSwagger } from '../api/client';
import { useToast } from '../components/ToastProvider';
import { useAdminAuth } from '../context/AuthContext';

export function LoginPage() {
  const auth = useAdminAuth();
  const toast = useToast();

  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);

  // Server URL configuration modal
  const [showServerModal, setShowServerModal] = useState(false);
  const [serverDraft, setServerDraft] = useState(auth.baseUrl);
  const [probingServer, setProbingServer] = useState(false);
  const [probeMessage, setProbeMessage] = useState<string | null>(null);
  const [probeSuccess, setProbeSuccess] = useState(false);

  // Forgot password 3-step OTP modal
  const [showForgotModal, setShowForgotModal] = useState(false);
  const [otpStep, setOtpStep] = useState<0 | 1 | 2>(0);
  const [recoveryEmail, setRecoveryEmail] = useState('');
  const [otpCode, setOtpCode] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [recoveryBusy, setRecoveryBusy] = useState(false);
  const [recoveryError, setRecoveryError] = useState<string | null>(null);

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    if (!email.trim() || !password) return;
    const ok = await auth.loginAsAdmin(email, password);
    if (ok) {
      toast.notifySuccess('Đăng nhập Cổng Quản trị PetCareVN thành công!');
    }
  };

  const handleSaveServer = async (testSwagger: boolean) => {
    const savedUrl = auth.updateServerUrl(serverDraft);
    setServerDraft(savedUrl);
    setProbeMessage(null);

    if (!testSwagger) {
      toast.notifySuccess(`Đã lưu máy chủ API: ${savedUrl}`);
      setShowServerModal(false);
      return;
    }

    setProbingServer(true);
    try {
      const info = await inspectBackendSwagger(savedUrl);
      setProbeSuccess(true);
      setProbeMessage(
        `Kết nối thành công tới ${info.title} (${info.version}) • Đã đồng bộ ${info.operations.length} API endpoints.`,
      );
      toast.notifySuccess('Đã kết nối và đồng bộ Swagger Backend!');
    } catch (err) {
      setProbeSuccess(false);
      setProbeMessage(
        err instanceof Error
          ? err.message
          : 'Không thể kết nối tới Swagger Backend.',
      );
    } finally {
      setProbingServer(false);
    }
  };

  const handleSendOtp = async (e: FormEvent) => {
    e.preventDefault();
    setRecoveryBusy(true);
    setRecoveryError(null);
    try {
      const msg = await authAdminApi.forgotPassword(recoveryEmail);
      toast.notifySuccess(msg);
      setOtpStep(1);
    } catch (err) {
      setRecoveryError(
        err instanceof ApiError ? err.message : 'Không thể gửi mã OTP.',
      );
    } finally {
      setRecoveryBusy(false);
    }
  };

  const handleVerifyOtp = async (e: FormEvent) => {
    e.preventDefault();
    setRecoveryBusy(true);
    setRecoveryError(null);
    try {
      const msg = await authAdminApi.verifyOtp(recoveryEmail, otpCode);
      toast.notifySuccess(msg);
      setOtpStep(2);
    } catch (err) {
      setRecoveryError(
        err instanceof ApiError ? err.message : 'Mã OTP không hợp lệ.',
      );
    } finally {
      setRecoveryBusy(false);
    }
  };

  const handleResetPassword = async (e: FormEvent) => {
    e.preventDefault();
    setRecoveryBusy(true);
    setRecoveryError(null);
    try {
      const msg = await authAdminApi.resetPassword({
        email: recoveryEmail,
        otp: otpCode,
        newPassword,
        confirmNewPassword: confirmPassword,
      });
      toast.notifySuccess(msg);
      setEmail(recoveryEmail);
      setShowForgotModal(false);
      setOtpStep(0);
    } catch (err) {
      setRecoveryError(
        err instanceof ApiError ? err.message : 'Không thể đặt lại mật khẩu.',
      );
    } finally {
      setRecoveryBusy(false);
    }
  };

  return (
    <div className="login-shell">
      <section className="login-showcase">
        <div>
          <div className="login-logo-card">
            <img src="/images/petcare_logo.png" alt="PetCareVN Logo" />
          </div>
          <div style={{ marginTop: 28 }}>
            <span
              className="badge"
              style={{
                background: 'rgba(255,255,255,0.16)',
                color: '#ffffff',
                marginBottom: 12,
              }}
            >
              <ShieldCheck size={14} /> CỔNG QUẢN TRỊ VIÊN • ADMIN PORTAL
            </span>
            <h1 style={{ fontSize: 32, margin: '8px 0 12px', lineHeight: 1.25 }}>
              Quản trị danh mục động & hệ sinh thái PetCareVN
            </h1>
            <p
              style={{
                fontSize: 15,
                lineHeight: 1.6,
                color: 'rgba(255,255,255,0.86)',
                maxWidth: 500,
              }}
            >
              Toàn quyền quản lý Loài thú cưng (PetSpecies), Giống (1 Loài → N
              Giống), Phân loại mốc y tế (MedicalRecordTypes) và tài khoản người
              dùng đồng bộ tức thời với ứng dụng Mobile.
            </p>
          </div>
          <div className="login-artwork-frame">
            <img
              src="/images/petcare_vet_clinic.jpg"
              alt="PetCareVN Veterinary Clinic"
            />
          </div>
        </div>
        <div style={{ fontSize: 13, color: 'rgba(255,255,255,0.75)' }}>
          PetCareVN System Administration • Kết nối trực tiếp PetCareVN_BE REST API
        </div>
      </section>

      <section className="login-panel">
        <div
          style={{
            width: '100%',
            maxWidth: 440,
            display: 'flex',
            justifyContent: 'flex-end',
            marginBottom: 14,
          }}
        >
          <button
            type="button"
            className="server-pill"
            onClick={() => {
              setServerDraft(auth.baseUrl);
              setProbeMessage(null);
              setShowServerModal(true);
            }}
          >
            <Server size={14} />
            <span className="mono">{auth.baseUrl}</span>
          </button>
        </div>

        <div className="login-card">
          <div style={{ marginBottom: 22 }}>
            <div
              style={{
                display: 'inline-flex',
                alignItems: 'center',
                gap: 6,
                fontSize: 12,
                fontWeight: 700,
                color: 'var(--primary)',
                background: 'var(--primary-tint)',
                padding: '4px 10px',
                borderRadius: 999,
                marginBottom: 10,
              }}
            >
              <ShieldCheck size={14} /> DÀNH RIÊNG CHO ADMIN
            </div>
            <h2 style={{ margin: '0 0 6px', fontSize: 24 }}>
              Đăng nhập Quản trị
            </h2>
            <p style={{ margin: 0, fontSize: 13.5, color: 'var(--text-muted)' }}>
              Sử dụng tài khoản có vai trò <strong>Admin</strong> trên
              PetCareVN_BE để tiếp tục.
            </p>
          </div>

          {auth.error && (
            <div className="alert alert-error">
              <AlertCircle size={18} style={{ flexShrink: 0, marginTop: 1 }} />
              <span>{auth.error}</span>
            </div>
          )}

          <form onSubmit={handleSubmit}>
            <div className="field">
              <label htmlFor="admin-email">Email Quản trị viên</label>
              <div style={{ position: 'relative' }}>
                <Mail
                  size={16}
                  style={{
                    position: 'absolute',
                    left: 12,
                    top: 12,
                    color: 'var(--text-muted)',
                  }}
                />
                <input
                  id="admin-email"
                  type="email"
                  className="input"
                  style={{ paddingLeft: 36 }}
                  placeholder="admin@petcare.vn"
                  value={email}
                  onChange={(e) => {
                    auth.clearError();
                    setEmail(e.target.value);
                  }}
                  required
                />
              </div>
              {auth.fieldErrors.email?.[0] && (
                <span className="field-error">{auth.fieldErrors.email[0]}</span>
              )}
            </div>

            <div className="field">
              <label htmlFor="admin-password">Mật khẩu</label>
              <div style={{ position: 'relative' }}>
                <Lock
                  size={16}
                  style={{
                    position: 'absolute',
                    left: 12,
                    top: 12,
                    color: 'var(--text-muted)',
                  }}
                />
                <input
                  id="admin-password"
                  type={showPassword ? 'text' : 'password'}
                  className="input"
                  style={{ paddingLeft: 36, paddingRight: 38 }}
                  placeholder="Nhập mật khẩu quản trị"
                  value={password}
                  onChange={(e) => {
                    auth.clearError();
                    setPassword(e.target.value);
                  }}
                  required
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((s) => !s)}
                  style={{
                    position: 'absolute',
                    right: 8,
                    top: 7,
                    background: 'transparent',
                    border: 'none',
                    color: 'var(--text-muted)',
                    cursor: 'pointer',
                    padding: 4,
                  }}
                  title={showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu'}
                >
                  {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
              {auth.fieldErrors.password?.[0] && (
                <span className="field-error">
                  {auth.fieldErrors.password[0]}
                </span>
              )}
            </div>

            <div
              style={{
                display: 'flex',
                justifyContent: 'flex-end',
                marginBottom: 16,
              }}
            >
              <button
                type="button"
                onClick={() => {
                  setRecoveryEmail(email);
                  setRecoveryError(null);
                  setOtpStep(0);
                  setShowForgotModal(true);
                }}
                style={{
                  background: 'transparent',
                  border: 'none',
                  color: 'var(--primary)',
                  fontSize: 13,
                  fontWeight: 600,
                  cursor: 'pointer',
                }}
              >
                Quên mật khẩu?
              </button>
            </div>

            <button
              type="submit"
              className="btn btn-primary"
              style={{ width: '100%', padding: '11px 16px', fontSize: 14.5 }}
              disabled={auth.isLoading}
            >
              {auth.isLoading ? 'Đang xác thực quyền Admin...' : 'Đăng nhập Admin'}
            </button>
          </form>
        </div>
      </section>

      {/* Server Config Modal */}
      {showServerModal && (
        <div className="modal-backdrop">
          <div className="modal-card">
            <div className="modal-header">
              <h3 style={{ margin: 0, fontSize: 18 }}>
                Cấu hình máy chủ PetCareVN_BE
              </h3>
              <button
                type="button"
                className="btn-icon"
                onClick={() => setShowServerModal(false)}
              >
                <X size={16} />
              </button>
            </div>
            <p
              style={{
                marginTop: 0,
                fontSize: 13.5,
                color: 'var(--text-secondary)',
              }}
            >
              Nhập địa chỉ Backend ASP.NET Core (ví dụ:{' '}
              <code className="mono">http://localhost:5050</code>). Bạn có thể
              lưu trước và kết nối bất cứ khi nào bật Backend.
            </p>
            <div className="field">
              <label>API Base URL</label>
              <input
                type="url"
                className="input mono"
                value={serverDraft}
                onChange={(e) => setServerDraft(e.target.value)}
                placeholder="http://localhost:5050"
              />
            </div>

            {probeMessage && (
              <div
                className={`alert ${
                  probeSuccess ? 'alert-success' : 'alert-warning'
                }`}
              >
                {probeSuccess ? (
                  <CheckCircle2 size={18} style={{ flexShrink: 0 }} />
                ) : (
                  <AlertCircle size={18} style={{ flexShrink: 0 }} />
                )}
                <span>{probeMessage}</span>
              </div>
            )}

            <div className="modal-actions">
              <button
                type="button"
                className="btn btn-outline"
                disabled={probingServer}
                onClick={() => handleSaveServer(true)}
              >
                {probingServer ? 'Đang kiểm tra...' : 'Lưu & Kiểm tra Swagger'}
              </button>
              <button
                type="button"
                className="btn btn-primary"
                disabled={probingServer}
                onClick={() => handleSaveServer(false)}
              >
                Lưu địa chỉ API
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Forgot Password OTP Modal */}
      {showForgotModal && (
        <div className="modal-backdrop">
          <div className="modal-card">
            <div className="modal-header">
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <KeyRound size={18} color="var(--primary)" />
                <h3 style={{ margin: 0, fontSize: 18 }}>
                  Khôi phục mật khẩu Admin (Bước {otpStep + 1}/3)
                </h3>
              </div>
              <button
                type="button"
                className="btn-icon"
                onClick={() => setShowForgotModal(false)}
              >
                <X size={16} />
              </button>
            </div>

            {recoveryError && (
              <div className="alert alert-error">
                <AlertCircle size={17} style={{ flexShrink: 0 }} />
                <span>{recoveryError}</span>
              </div>
            )}

            {otpStep === 0 && (
              <form onSubmit={handleSendOtp}>
                <div className="field">
                  <label>Email tài khoản Quản trị</label>
                  <input
                    type="email"
                    className="input"
                    value={recoveryEmail}
                    onChange={(e) => setRecoveryEmail(e.target.value)}
                    placeholder="admin@petcare.vn"
                    required
                  />
                </div>
                <div className="modal-actions">
                  <button
                    type="button"
                    className="btn btn-outline"
                    onClick={() => setShowForgotModal(false)}
                  >
                    Hủy
                  </button>
                  <button
                    type="submit"
                    className="btn btn-primary"
                    disabled={recoveryBusy}
                  >
                    {recoveryBusy ? 'Đang gửi OTP...' : 'Gửi mã OTP'}
                  </button>
                </div>
              </form>
            )}

            {otpStep === 1 && (
              <form onSubmit={handleVerifyOtp}>
                <div className="field">
                  <label>Mã OTP 6 chữ số (đã gửi tới {recoveryEmail})</label>
                  <input
                    type="text"
                    className="input mono"
                    maxLength={6}
                    value={otpCode}
                    onChange={(e) => setOtpCode(e.target.value)}
                    placeholder="123456"
                    required
                  />
                </div>
                <div className="modal-actions">
                  <button
                    type="button"
                    className="btn btn-outline"
                    onClick={() => setOtpStep(0)}
                  >
                    Đổi Email
                  </button>
                  <button
                    type="submit"
                    className="btn btn-primary"
                    disabled={recoveryBusy}
                  >
                    {recoveryBusy ? 'Đang xác thực...' : 'Xác thực OTP'}
                  </button>
                </div>
              </form>
            )}

            {otpStep === 2 && (
              <form onSubmit={handleResetPassword}>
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
                    value={confirmPassword}
                    onChange={(e) => setConfirmPassword(e.target.value)}
                    required
                  />
                </div>
                <div className="modal-actions">
                  <button
                    type="submit"
                    className="btn btn-primary"
                    disabled={recoveryBusy}
                  >
                    {recoveryBusy ? 'Đang cập nhật...' : 'Đặt lại mật khẩu'}
                  </button>
                </div>
              </form>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
