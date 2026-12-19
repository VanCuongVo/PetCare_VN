import { useCallback, useEffect, useState } from 'react';
import {
  Activity,
  AlertTriangle,
  ArrowRight,
  Layers,
  PawPrint,
  RefreshCw,
  Stethoscope,
  Users,
} from 'lucide-react';
import { catalogAdminApi, usersAdminApi } from '../api/adminService';
import type { MedicalRecordType, PetSpecies } from '../types/api';

export type AdminTabKey =
  | 'dashboard'
  | 'species-breeds'
  | 'medical-types'
  | 'ocr-config'
  | 'ocr-doc-categories'
  | 'users'
  | 'settings';

export function DashboardPage({
  onNavigate,
}: {
  onNavigate: (tab: AdminTabKey) => void;
}) {
  const [species, setSpecies] = useState<PetSpecies[]>([]);
  const [recordTypes, setRecordTypes] = useState<MedicalRecordType[]>([]);
  const [totalUsers, setTotalUsers] = useState<number | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadOverview = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [spList, rtList] = await Promise.all([
        catalogAdminApi.listSpecies({ includeBreeds: true }),
        catalogAdminApi.listMedicalRecordTypes(),
      ]);
      setSpecies(spList);
      setRecordTypes(rtList);

      // Users endpoint is optional depending on backend implementation
      usersAdminApi
        .listUsers({ page: 1, pageSize: 1 })
        .then((paged) => setTotalUsers(paged.totalCount))
        .catch(() => setTotalUsers(null));
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : 'Chưa thể tải dữ liệu tổng quan từ máy chủ.',
      );
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadOverview();
  }, [loadOverview]);

  const totalBreeds = species.reduce(
    (sum, item) => sum + (item.breeds?.length || 0),
    0,
  );
  const activeSpecies = species.filter(
    (s) => s.status.toLowerCase() === 'active',
  ).length;
  const activeRecordTypes = recordTypes.filter(
    (t) => t.status.toLowerCase() === 'active',
  ).length;

  return (
    <div>
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 16,
          marginBottom: 22,
        }}
      >
        <div>
          <h1 style={{ margin: '0 0 4px', fontSize: 24 }}>
            Tổng quan Quản trị Hệ thống
          </h1>
          <p style={{ margin: 0, fontSize: 13.5, color: 'var(--text-muted)' }}>
            Theo dõi dữ liệu danh mục động do Admin quản lý trên PetCareVN_BE.
          </p>
        </div>
        <button
          type="button"
          className="btn btn-outline"
          onClick={loadOverview}
          disabled={loading}
        >
          <RefreshCw size={15} />
          {loading ? 'Đang tải...' : 'Đồng bộ dữ liệu'}
        </button>
      </div>

      {error && (
        <div className="alert alert-warning">
          <AlertTriangle size={18} style={{ flexShrink: 0, marginTop: 1 }} />
          <div style={{ flex: 1 }}>
            <strong>Chưa kết nối được dữ liệu từ Backend:</strong> {error}
            <div style={{ marginTop: 6 }}>
              <button
                type="button"
                className="btn btn-outline"
                style={{ padding: '5px 11px', fontSize: 12.5 }}
                onClick={() => onNavigate('settings')}
              >
                Mở Cấu hình API & Swagger
              </button>
            </div>
          </div>
        </div>
      )}

      {/* KPI Summary Grid */}
      <div className="kpi-grid" style={{ marginBottom: 22 }}>
        <div className="kpi-card">
          <div>
            <div style={{ fontSize: 13, color: 'var(--text-muted)', fontWeight: 600 }}>
              Loài thú cưng (PetSpecies)
            </div>
            <div className="kpi-value">{species.length}</div>
            <div style={{ fontSize: 12, color: 'var(--safe)' }}>
              {activeSpecies} đang hoạt động
            </div>
          </div>
          <div
            className="kpi-icon"
            style={{ background: 'var(--primary-tint)', color: 'var(--primary)' }}
          >
            <PawPrint size={22} />
          </div>
        </div>

        <div className="kpi-card">
          <div>
            <div style={{ fontSize: 13, color: 'var(--text-muted)', fontWeight: 600 }}>
              Giống thú cưng (PetBreeds)
            </div>
            <div className="kpi-value">{totalBreeds}</div>
            <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
              Quan hệ 1 Loài → N Giống
            </div>
          </div>
          <div
            className="kpi-icon"
            style={{ background: '#e0f2fe', color: '#0369a1' }}
          >
            <Layers size={22} />
          </div>
        </div>

        <div className="kpi-card">
          <div>
            <div style={{ fontSize: 13, color: 'var(--text-muted)', fontWeight: 600 }}>
              Phân loại mốc y tế
            </div>
            <div className="kpi-value">{recordTypes.length}</div>
            <div style={{ fontSize: 12, color: 'var(--safe)' }}>
              {activeRecordTypes} đang kích hoạt
            </div>
          </div>
          <div
            className="kpi-icon"
            style={{ background: '#fef3c7', color: '#b45309' }}
          >
            <Stethoscope size={22} />
          </div>
        </div>

        <div className="kpi-card">
          <div>
            <div style={{ fontSize: 13, color: 'var(--text-muted)', fontWeight: 600 }}>
              Người dùng hệ thống
            </div>
            <div className="kpi-value">
              {totalUsers !== null ? totalUsers : '—'}
            </div>
            <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
              {totalUsers !== null ? 'Tài khoản đã đăng ký' : 'Chờ kết nối API Users'}
            </div>
          </div>
          <div
            className="kpi-icon"
            style={{ background: '#ede9fe', color: '#6d28d9' }}
          >
            <Users size={22} />
          </div>
        </div>
      </div>

      {/* Two-column catalog preview */}
      <div
        style={{
          display: 'grid',
          gridTemplateColumns: '1.15fr 1fr',
          gap: 20,
          marginBottom: 22,
        }}
      >
        <div className="card card-pad">
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              marginBottom: 14,
            }}
          >
            <h3 style={{ margin: 0, fontSize: 16 }}>
              Phân bổ Giống theo Loài (1 Loài → N Giống)
            </h3>
            <button
              type="button"
              className="btn btn-outline"
              style={{ padding: '6px 11px', fontSize: 12.5 }}
              onClick={() => onNavigate('species-breeds')}
            >
              Quản lý <ArrowRight size={14} />
            </button>
          </div>

          {species.length === 0 ? (
            <div className="empty-box">
              <img src="/images/petcare_home_care.jpg" alt="PetSpecies" />
              <div style={{ fontWeight: 600, color: 'var(--text-secondary)' }}>
                Chưa có dữ liệu Loài & Giống
              </div>
              <div style={{ fontSize: 13, marginTop: 4 }}>
                Kết nối máy chủ hoặc thêm mới Loài đầu tiên trong mục Quản lý Loài & Giống.
              </div>
            </div>
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
              {species.map((sp) => (
                <div
                  key={sp.id}
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    padding: '11px 14px',
                    borderRadius: 10,
                    background: 'var(--bg-subtle)',
                    border: '1px solid var(--border)',
                  }}
                >
                  <div>
                    <div style={{ fontWeight: 600 }}>
                      {sp.name}{' '}
                      <span
                        className="mono"
                        style={{ fontSize: 12, color: 'var(--text-muted)' }}
                      >
                        ({sp.code})
                      </span>
                    </div>
                    <div style={{ fontSize: 12.5, color: 'var(--text-muted)' }}>
                      {sp.breeds?.length || 0} giống đã khai báo • Thứ tự #{sp.displayOrder}
                    </div>
                  </div>
                  <span
                    className={`badge ${
                      sp.status.toLowerCase() === 'active'
                        ? 'badge-active'
                        : 'badge-inactive'
                    }`}
                  >
                    {sp.status}
                  </span>
                </div>
              ))}
            </div>
          )}
        </div>

        <div className="card card-pad">
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              marginBottom: 14,
            }}
          >
            <h3 style={{ margin: 0, fontSize: 16 }}>
              Phân loại Mốc Y tế (MedicalRecordTypes)
            </h3>
            <button
              type="button"
              className="btn btn-outline"
              style={{ padding: '6px 11px', fontSize: 12.5 }}
              onClick={() => onNavigate('medical-types')}
            >
              Quản lý <ArrowRight size={14} />
            </button>
          </div>

          {recordTypes.length === 0 ? (
            <div className="empty-box">
              <img src="/images/petcare_grooming_care.jpg" alt="Medical Types" />
              <div style={{ fontWeight: 600, color: 'var(--text-secondary)' }}>
                Chưa có Phân loại mốc y tế
              </div>
              <div style={{ fontSize: 13, marginTop: 4 }}>
                Admin có thể tạo động Tiêm phòng, Tẩy giun, Khám bệnh, Phẫu thuật...
              </div>
            </div>
          ) : (
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10 }}>
              {recordTypes.map((rt) => {
                const color = rt.colorHex || '#0D9488';
                return (
                  <div
                    key={rt.id}
                    style={{
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: 8,
                      padding: '8px 13px',
                      borderRadius: 999,
                      border: `1px solid ${color}40`,
                      background: `${color}12`,
                    }}
                  >
                    <span
                      style={{
                        width: 10,
                        height: 10,
                        borderRadius: '50%',
                        background: color,
                      }}
                    />
                    <span style={{ fontWeight: 600, fontSize: 13.5 }}>
                      {rt.name}
                    </span>
                    <span
                      className="mono"
                      style={{ fontSize: 11, color: 'var(--text-muted)' }}
                    >
                      {rt.code}
                    </span>
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </div>

      {/* Quick Architecture Banner */}
      <div
        className="card card-pad"
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          gap: 20,
          background: 'linear-gradient(90deg, #f0fdfa 0%, #ffffff 100%)',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
          <div
            className="kpi-icon"
            style={{ background: 'var(--primary)', color: '#ffffff' }}
          >
            <Activity size={22} />
          </div>
          <div>
            <div style={{ fontWeight: 700, fontSize: 15 }}>
              Đồng bộ thời gian thực với ứng dụng Flutter Mobile
            </div>
            <div style={{ fontSize: 13.5, color: 'var(--text-secondary)', marginTop: 2 }}>
              Mọi thay đổi Thêm / Sửa / Đổi trạng thái / Xóa trên cổng Web Admin
              sẽ tự động cập nhật trên màn hình Thêm thú cưng, Lịch nhắc và
              Gemini OCR của người dùng Mobile.
            </div>
          </div>
        </div>
        <img
          src="/images/petcare_logo.png"
          alt="PetCareVN"
          style={{
            height: 52,
            background: '#ffffff',
            padding: '4px 10px',
            borderRadius: 10,
            border: '1px solid var(--border)',
          }}
        />
      </div>
    </div>
  );
}
