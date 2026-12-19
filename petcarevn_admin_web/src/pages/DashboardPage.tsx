import { useCallback, useEffect, useState } from 'react';
import {
  AlertTriangle,
  ArrowRight,
  CreditCard,
  HeartPulse,
  PawPrint,
  Stethoscope,
  Users,
} from 'lucide-react';
import { dashboardAdminApi } from '../api/adminService';
import type { AdminDashboardSummary } from '../types/api';

export type AdminTabKey =
  | 'dashboard'
  | 'species-breeds'
  | 'medical-types'
  | 'ocr-config'
  | 'ocr-doc-categories'
  | 'toxicity'
  | 'symptom-triage-config'
  | 'ai-packages'
  | 'ai-orders'
  | 'users'
  | 'settings';

const formatVnd = (n: number) => `${n.toLocaleString('vi-VN')} đ`;

export function DashboardPage({
  onNavigate,
}: {
  onNavigate: (tab: AdminTabKey) => void;
}) {
  const [data, setData] = useState<AdminDashboardSummary | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadSummary = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await dashboardAdminApi.getSummary();
      setData(res);
    } catch {
      setError('Không tải được thống kê tổng quan. Hãy đảm bảo Backend đã khởi động lại.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadSummary();
  }, [loadSummary]);

  const triageTotal = data?.totalTriageScans || 0;
  const pct = (val: number) =>
    triageTotal > 0 ? Math.round((val / triageTotal) * 100) : 0;

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
      <div className="page-header">
        <div>
          <h1 className="page-title">Tổng quan hệ thống</h1>
          <p className="page-subtitle">
            Số liệu thời gian thực từ cơ sở dữ liệu PetCareVN.
          </p>
        </div>
      </div>

      {error && (
        <div
          className="card"
          style={{
            padding: 14,
            background: '#fef3c7',
            border: '1px solid #fde68a',
            color: '#92400e',
            fontSize: 13.5,
          }}
        >
          {error}
        </div>
      )}

      {/* 6 KPI Cards */}
      <div
        style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(3, minmax(0, 1fr))',
          gap: 14,
        }}
      >
        <KpiCard
          icon={<Users size={20} />}
          color="#0d9488"
          bg="#ccfbf1"
          label="Người dùng"
          value={loading ? '—' : String(data?.totalUsers ?? 0)}
          sub={loading ? '' : `${data?.activeUsers ?? 0} đang hoạt động`}
          onClick={() => onNavigate('users')}
        />
        <KpiCard
          icon={<PawPrint size={20} />}
          color="#0284c7"
          bg="#e0f2fe"
          label="Hồ sơ thú cưng"
          value={loading ? '—' : String(data?.totalPets ?? 0)}
          sub={loading ? '' : `${data?.totalSpecies ?? 0} loài • ${data?.totalBreeds ?? 0} giống`}
          onClick={() => onNavigate('species-breeds')}
        />
        <KpiCard
          icon={<Stethoscope size={20} />}
          color="#7c3aed"
          bg="#ede9fe"
          label="Mốc y tế / Sổ tiêm"
          value={loading ? '—' : String(data?.totalMedicalRecords ?? 0)}
          sub={loading ? '' : `${data?.completedMedicalRecords ?? 0} đã hoàn thành`}
          onClick={() => onNavigate('medical-types')}
        />
        <KpiCard
          icon={<CreditCard size={20} />}
          color="#15803d"
          bg="#dcfce7"
          label="Doanh thu gói AI"
          value={loading ? '—' : formatVnd(data?.totalRevenueVnd ?? 0)}
          sub={loading ? '' : `${data?.paidAiOrders ?? 0} đã thanh toán • ${data?.pendingAiOrders ?? 0} chờ duyệt`}
          onClick={() => onNavigate('ai-orders')}
        />
        <KpiCard
          icon={<HeartPulse size={20} />}
          color="#0f766e"
          bg="#f0fdfa"
          label="Lượt AI sàng lọc"
          value={loading ? '—' : String(data?.totalTriageScans ?? 0)}
          sub={loading ? '' : `${data?.triageRedCount ?? 0} cảnh báo đỏ`}
          onClick={() => onNavigate('symptom-triage-config')}
        />
        <KpiCard
          icon={<AlertTriangle size={20} />}
          color="#dc2626"
          bg="#fee2e2"
          label="Thực phẩm & Cây độc"
          value={loading ? '—' : String(data?.totalToxicityItems ?? 0)}
          sub="Đang đồng bộ cho AI & Mobile"
          onClick={() => onNavigate('toxicity')}
        />
      </div>

      {/* Middle Row: AI Risk Breakdown + System Catalog Summary */}
      <div
        style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))',
          gap: 16,
        }}
      >
        <div className="card" style={{ padding: 20 }}>
          <h2 style={{ fontSize: 16, fontWeight: 700, marginBottom: 14 }}>
            Phân bố mức độ sàng lọc AI
          </h2>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
            <RiskBar
              label="Xanh — Theo dõi tại nhà"
              count={data?.triageGreenCount ?? 0}
              percent={pct(data?.triageGreenCount ?? 0)}
              color="#15803d"
              bg="#dcfce7"
            />
            <RiskBar
              label="Vàng — Nên khám trong 24h"
              count={data?.triageYellowCount ?? 0}
              percent={pct(data?.triageYellowCount ?? 0)}
              color="#b45309"
              bg="#fef3c7"
            />
            <RiskBar
              label="Đỏ — Cần đi cấp cứu ngay"
              count={data?.triageRedCount ?? 0}
              percent={pct(data?.triageRedCount ?? 0)}
              color="#dc2626"
              bg="#fee2e2"
            />
          </div>
        </div>

        <div className="card" style={{ padding: 20 }}>
          <h2 style={{ fontSize: 16, fontWeight: 700, marginBottom: 14 }}>
            Lối tắt quản trị nhanh
          </h2>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <QuickLinkRow
              title="Loài & Giống thú cưng"
              meta={`${data?.totalSpecies ?? 0} loài • ${data?.totalBreeds ?? 0} giống`}
              onClick={() => onNavigate('species-breeds')}
            />
            <QuickLinkRow
              title="Phân loại mốc y tế"
              meta={`${data?.totalRecordTypes ?? 0} phân loại`}
              onClick={() => onNavigate('medical-types')}
            />
            <QuickLinkRow
              title="Đơn mua gói lượt AI"
              meta={`${data?.pendingAiOrders ?? 0} đơn chờ duyệt`}
              onClick={() => onNavigate('ai-orders')}
            />
            <QuickLinkRow
              title="Gói cước & Lượt AI"
              meta="Cấu hình giá & quyền lợi"
              onClick={() => onNavigate('ai-packages')}
            />
          </div>
        </div>
      </div>

      {/* Bottom Row: Recent Orders & Recent Users */}
      <div
        style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(340px, 1fr))',
          gap: 16,
        }}
      >
        <div className="card" style={{ padding: 20 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
            <h2 style={{ fontSize: 16, fontWeight: 700 }}>Đơn mua gói gần đây</h2>
            <button type="button" className="btn btn-secondary btn-sm" onClick={() => onNavigate('ai-orders')}>
              Xem tất cả
            </button>
          </div>
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Mã đơn</th>
                  <th>Gói</th>
                  <th>Số tiền</th>
                  <th>Trạng thái</th>
                </tr>
              </thead>
              <tbody>
                {(data?.recentOrders ?? []).map((o) => (
                  <tr key={o.orderCode}>
                    <td className="mono" style={{ fontSize: 12.5, fontWeight: 600 }}>{o.orderCode}</td>
                    <td>{o.packageName}</td>
                    <td>{formatVnd(o.amountVnd)}</td>
                    <td>
                      <span className={`badge ${o.status === 'PAID' ? 'badge-active' : o.status === 'PENDING' ? 'badge-admin' : 'badge-inactive'}`}>
                        {o.status === 'PAID' ? 'Đã trả' : o.status === 'PENDING' ? 'Chờ duyệt' : 'Đã hủy'}
                      </span>
                    </td>
                  </tr>
                ))}
                {(data?.recentOrders ?? []).length === 0 && (
                  <tr>
                    <td colSpan={4} style={{ textAlign: 'center', padding: 20, color: '#64748b' }}>
                      Chưa có đơn hàng nào.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </div>

        <div className="card" style={{ padding: 20 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
            <h2 style={{ fontSize: 16, fontWeight: 700 }}>Người dùng mới nhất</h2>
            <button type="button" className="btn btn-secondary btn-sm" onClick={() => onNavigate('users')}>
              Xem tất cả
            </button>
          </div>
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Họ tên</th>
                  <th>Email</th>
                  <th>Vai trò</th>
                </tr>
              </thead>
              <tbody>
                {(data?.recentUsers ?? []).map((u) => (
                  <tr key={u.email}>
                    <td style={{ fontWeight: 600 }}>{u.fullName || '—'}</td>
                    <td style={{ color: '#475569', fontSize: 13 }}>{u.email}</td>
                    <td>
                      <span className={`badge ${u.role === 'Admin' ? 'badge-admin' : 'badge-active'}`}>
                        {u.role === 'Admin' ? 'Quản trị' : 'Chủ nuôi'}
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </div>
  );
}

function KpiCard({
  icon,
  color,
  bg,
  label,
  value,
  sub,
  onClick,
}: {
  icon: React.ReactNode;
  color: string;
  bg: string;
  label: string;
  value: string;
  sub: string;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      className="card"
      onClick={onClick}
      style={{
        padding: 18,
        textAlign: 'left',
        border: '1px solid var(--border)',
        cursor: 'pointer',
        display: 'flex',
        flexDirection: 'column',
        gap: 8,
      }}
    >
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <span style={{ fontSize: 13, color: '#64748b', fontWeight: 600 }}>{label}</span>
        <span
          style={{
            width: 34,
            height: 34,
            borderRadius: 10,
            background: bg,
            color,
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          {icon}
        </span>
      </div>
      <div style={{ fontSize: 24, fontWeight: 800, color: '#0f172a' }}>{value}</div>
      <div style={{ fontSize: 12, color: '#64748b' }}>{sub}</div>
    </button>
  );
}

function RiskBar({
  label,
  count,
  percent,
  color,
  bg,
}: {
  label: string;
  count: number;
  percent: number;
  color: string;
  bg: string;
}) {
  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 13, marginBottom: 6 }}>
        <span style={{ fontWeight: 600, color: '#0f172a' }}>{label}</span>
        <span style={{ color, fontWeight: 700 }}>
          {count} lượt ({percent}%)
        </span>
      </div>
      <div style={{ height: 10, borderRadius: 999, background: bg, overflow: 'hidden' }}>
        <div
          style={{
            height: '100%',
            width: `${Math.max(percent, count > 0 ? 6 : 0)}%`,
            background: color,
            borderRadius: 999,
            transition: 'width 0.3s ease',
          }}
        />
      </div>
    </div>
  );
}

function QuickLinkRow({
  title,
  meta,
  onClick,
}: {
  title: string;
  meta: string;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      style={{
        display: 'flex',
        justifyContent: 'space-between',
        alignItems: 'center',
        padding: '10px 12px',
        borderRadius: 10,
        border: '1px solid var(--border)',
        background: '#f8fafc',
        cursor: 'pointer',
        textAlign: 'left',
      }}
    >
      <div>
        <div style={{ fontWeight: 600, fontSize: 13.5, color: '#0f172a' }}>{title}</div>
        <div style={{ fontSize: 12, color: '#64748b' }}>{meta}</div>
      </div>
      <ArrowRight size={16} style={{ color: '#0d9488' }} />
    </button>
  );
}
