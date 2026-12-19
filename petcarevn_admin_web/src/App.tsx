import { useState } from 'react';
import {
  AlertTriangle,
  CreditCard,
  FileCheck2,
  HeartPulse,
  LayoutDashboard,
  LogOut,
  PawPrint,
  Receipt,
  ScanLine,
  Server,
  Settings,
  ShieldCheck,
  Stethoscope,
  Users,
} from 'lucide-react';
import { AuthProvider, useAdminAuth } from './context/AuthContext';
import { ToastProvider } from './components/ToastProvider';
import { AiOrdersPage } from './pages/AiOrdersPage';
import { AiPackagesPage } from './pages/AiPackagesPage';
import { DashboardPage, type AdminTabKey } from './pages/DashboardPage';
import { LoginPage } from './pages/LoginPage';
import { MedicalTypesPage } from './pages/MedicalTypesPage';
import { OcrConfigPage } from './pages/OcrConfigPage';
import { OcrDocCategoriesPage } from './pages/OcrDocCategoriesPage';
import { SymptomTriageConfigPage } from './pages/SymptomTriageConfigPage';
import { ToxicityItemsPage } from './pages/ToxicityItemsPage';
import { SettingsApiPage } from './pages/SettingsApiPage';
import { SpeciesBreedsPage } from './pages/SpeciesBreedsPage';
import { UsersPage } from './pages/UsersPage';

function AdminPortalShell() {
  const auth = useAdminAuth();
  const [activeTab, setActiveTab] = useState<AdminTabKey>('dashboard');

  if (!auth.isAuthenticated) {
    return <LoginPage />;
  }

  const adminName = auth.adminUser?.fullName || auth.adminUser?.email || 'Admin';
  const initials = adminName
    .split(' ')
    .filter(Boolean)
    .slice(-2)
    .map((part) => part[0]?.toUpperCase())
    .join('');

  return (
    <div className="admin-layout">
      <aside className="sidebar">
        <div className="sidebar-brand">
          <img src="/images/petcare_logo.png" alt="PetCareVN" />
          <div className="sidebar-brand-meta">
            <span className="sidebar-brand-title">PetCareVN</span>
            <span className="sidebar-brand-badge">Trang quản trị</span>
          </div>
        </div>

        <div className="sidebar-section-label">Quản trị trung tâm</div>
        <nav className="nav-list">
          <button
            type="button"
            className={`nav-btn ${activeTab === 'dashboard' ? 'active' : ''}`}
            onClick={() => setActiveTab('dashboard')}
          >
            <LayoutDashboard size={18} />
            <span>Tổng quan hệ thống</span>
          </button>

          <div className="sidebar-section-label" style={{ marginTop: 12 }}>
            Danh mục hệ thống
          </div>
          <button
            type="button"
            className={`nav-btn ${
              activeTab === 'species-breeds' ? 'active' : ''
            }`}
            onClick={() => setActiveTab('species-breeds')}
          >
            <PawPrint size={18} />
            <span>Loài & Giống thú cưng</span>
          </button>
          <button
            type="button"
            className={`nav-btn ${
              activeTab === 'medical-types' ? 'active' : ''
            }`}
            onClick={() => setActiveTab('medical-types')}
          >
            <Stethoscope size={18} />
            <span>Phân loại mốc y tế</span>
          </button>
          <button
            type="button"
            className={`nav-btn ${activeTab === 'ocr-config' ? 'active' : ''}`}
            onClick={() => setActiveTab('ocr-config')}
          >
            <ScanLine size={18} />
            <span>Cấu hình quét sổ</span>
          </button>
          <button
            type="button"
            className={`nav-btn ${
              activeTab === 'ocr-doc-categories' ? 'active' : ''
            }`}
            onClick={() => setActiveTab('ocr-doc-categories')}
          >
            <FileCheck2 size={18} />
            <span>Phân loại ảnh quét</span>
          </button>

          <div className="sidebar-section-label" style={{ marginTop: 12 }}>
            Tra cứu & Trợ lý AI
          </div>
          <button
            type="button"
            className={`nav-btn ${activeTab === 'toxicity' ? 'active' : ''}`}
            onClick={() => setActiveTab('toxicity')}
          >
            <AlertTriangle size={18} />
            <span>Thực phẩm & Cây độc hại</span>
          </button>
          <button
            type="button"
            className={`nav-btn ${
              activeTab === 'symptom-triage-config' ? 'active' : ''
            }`}
            onClick={() => setActiveTab('symptom-triage-config')}
          >
            <HeartPulse size={18} />
            <span>Sàng lọc triệu chứng</span>
          </button>
          <button
            type="button"
            className={`nav-btn ${activeTab === 'ai-packages' ? 'active' : ''}`}
            onClick={() => setActiveTab('ai-packages')}
          >
            <CreditCard size={18} />
            <span>Gói cước & Lượt AI</span>
          </button>
          <button
            type="button"
            className={`nav-btn ${activeTab === 'ai-orders' ? 'active' : ''}`}
            onClick={() => setActiveTab('ai-orders')}
          >
            <Receipt size={18} />
            <span>Đơn mua gói AI</span>
          </button>

          <div className="sidebar-section-label" style={{ marginTop: 12 }}>
            Hệ thống & Bảo mật
          </div>
          <button
            type="button"
            className={`nav-btn ${activeTab === 'users' ? 'active' : ''}`}
            onClick={() => setActiveTab('users')}
          >
            <Users size={18} />
            <span>Tài khoản người dùng</span>
          </button>
          <button
            type="button"
            className={`nav-btn ${activeTab === 'settings' ? 'active' : ''}`}
            onClick={() => setActiveTab('settings')}
          >
            <Settings size={18} />
            <span>Cấu hình kết nối</span>
          </button>
        </nav>

        <div className="sidebar-footer">
          <div className="admin-user-tile">
            <div className="admin-avatar">{initials || 'AD'}</div>
            <div style={{ minWidth: 0, flex: 1 }}>
              <div
                style={{
                  fontSize: 13.5,
                  fontWeight: 600,
                  color: '#ffffff',
                  whiteSpace: 'nowrap',
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                }}
              >
                {adminName}
              </div>
              <div
                style={{
                  fontSize: 11.5,
                  color: 'rgba(226,232,240,0.7)',
                  whiteSpace: 'nowrap',
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                }}
              >
                {auth.adminUser?.email}
              </div>
            </div>
          </div>

          <button
            type="button"
            className="nav-btn"
            style={{ color: '#fca5a5' }}
            onClick={() => auth.logout(false)}
          >
            <LogOut size={17} />
            <span>Đăng xuất</span>
          </button>
        </div>
      </aside>

      <div className="main-area">
        <header className="topbar">
          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <span className="badge badge-admin">
              <ShieldCheck size={13} /> Quản trị viên
            </span>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <button
              type="button"
              className="server-pill"
              onClick={() => setActiveTab('settings')}
              title="Bấm để cấu hình kết nối PetCareVN_BE"
            >
              <Server size={14} />
              <span className="mono">{auth.baseUrl}</span>
            </button>
          </div>
        </header>

        <main className="page-content">
          {activeTab === 'dashboard' && (
            <DashboardPage onNavigate={setActiveTab} />
          )}
          {activeTab === 'species-breeds' && <SpeciesBreedsPage />}
          {activeTab === 'medical-types' && <MedicalTypesPage />}
          {activeTab === 'ocr-config' && <OcrConfigPage />}
          {activeTab === 'ocr-doc-categories' && <OcrDocCategoriesPage />}
          {activeTab === 'toxicity' && <ToxicityItemsPage />}
          {activeTab === 'symptom-triage-config' && <SymptomTriageConfigPage />}
          {activeTab === 'ai-packages' && <AiPackagesPage />}
          {activeTab === 'ai-orders' && <AiOrdersPage />}
          {activeTab === 'users' && <UsersPage />}
          {activeTab === 'settings' && <SettingsApiPage />}
        </main>
      </div>
    </div>
  );
}

export default function App() {
  return (
    <ToastProvider>
      <AuthProvider>
        <AdminPortalShell />
      </AuthProvider>
    </ToastProvider>
  );
}
