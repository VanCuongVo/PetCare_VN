import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { CreditCard, Edit3, Plus, Trash2, X } from 'lucide-react';
import { aiPackagesAdminApi } from '../api/adminService';
import { ApiError } from '../api/client';
import { useToast } from '../components/ToastProvider';
import type { AiPackage, AiPackageType, UpsertAiPackagePayload } from '../types/api';

const DEFAULT_FORM: UpsertAiPackagePayload = {
  code: '',
  name: '',
  packageType: 'CREDIT_PACK',
  priceVnd: 29000,
  creditsAmount: 10,
  durationDays: 0,
  isUnlimited: false,
  description: '',
  displayOrder: 10,
  isActive: true,
};

const formatVnd = (n: number) => `${n.toLocaleString('vi-VN')} đ`;

export function AiPackagesPage() {
  const toast = useToast();
  const [items, setItems] = useState<AiPackage[]>([]);
  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<AiPackage | null>(null);
  const [saving, setSaving] = useState(false);
  const [form, setForm] = useState<UpsertAiPackagePayload>(DEFAULT_FORM);

  const loadItems = useCallback(async () => {
    try {
      setItems(await aiPackagesAdminApi.list());
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Không thể tải danh sách gói AI.');
    }
  }, [toast]);

  useEffect(() => {
    loadItems();
  }, [loadItems]);

  function openCreate() {
    setEditing(null);
    setForm({ ...DEFAULT_FORM, displayOrder: items.length + 1 });
    setModalOpen(true);
  }

  function openEdit(pkg: AiPackage) {
    setEditing(pkg);
    setForm({
      code: pkg.code,
      name: pkg.name,
      packageType: pkg.packageType,
      priceVnd: pkg.priceVnd,
      creditsAmount: pkg.creditsAmount,
      durationDays: pkg.durationDays,
      isUnlimited: pkg.isUnlimited,
      description: pkg.description ?? '',
      displayOrder: pkg.displayOrder,
      isActive: pkg.isActive,
    });
    setModalOpen(true);
  }

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setSaving(true);
    try {
      const payload: UpsertAiPackagePayload = {
        ...form,
        code: form.code.trim().toUpperCase(),
        name: form.name.trim(),
        priceVnd: Number(form.priceVnd) || 0,
        creditsAmount: Number(form.creditsAmount) || 0,
        durationDays: Number(form.durationDays) || 0,
        description: form.description?.trim() || null,
        displayOrder: Number(form.displayOrder) || 0,
      };
      if (editing) {
        await aiPackagesAdminApi.update(editing.id, payload);
        toast.notifySuccess(`Đã cập nhật gói "${payload.name}".`);
      } else {
        await aiPackagesAdminApi.create(payload);
        toast.notifySuccess(`Đã tạo gói "${payload.name}".`);
      }
      setModalOpen(false);
      await loadItems();
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Lưu gói thất bại.');
    } finally {
      setSaving(false);
    }
  }

  async function handleToggle(pkg: AiPackage) {
    try {
      await aiPackagesAdminApi.toggleActive(pkg.id);
      toast.notifySuccess(pkg.isActive ? `Đã ngừng bán "${pkg.name}".` : `Đã mở bán "${pkg.name}".`);
      await loadItems();
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Đổi trạng thái thất bại.');
    }
  }

  async function handleDelete(pkg: AiPackage) {
    if (!window.confirm(`Xóa gói "${pkg.name}"?`)) return;
    try {
      await aiPackagesAdminApi.delete(pkg.id);
      toast.notifySuccess(`Đã xóa gói "${pkg.name}".`);
      await loadItems();
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Không thể xóa gói.');
    }
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
      <div className="page-header">
        <div>
          <h1 className="page-title" style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <CreditCard size={24} style={{ color: '#0d9488' }} />
            Gói cước & Lượt AI
          </h1>
          <p className="page-subtitle">
            Dùng chung cho cả <strong>Quét sổ tiêm OCR</strong> và <strong>Sàng lọc triệu chứng AI</strong>.
          </p>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          <button type="button" className="btn btn-primary" onClick={openCreate}>
            <Plus size={16} /> Thêm gói mới
          </button>
        </div>
      </div>

      <div className="card" style={{ padding: 18 }}>
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Mã</th>
                <th>Tên gói</th>
                <th>Loại</th>
                <th>Giá (VND)</th>
                <th>Quyền lợi</th>
                <th>Trạng thái</th>
                <th style={{ textAlign: 'right' }}>Thao tác</th>
              </tr>
            </thead>
            <tbody>
              {items.map((pkg) => (
                <tr key={pkg.id}>
                  <td className="mono" style={{ fontWeight: 600 }}>{pkg.code}</td>
                  <td>
                    <div style={{ fontWeight: 600 }}>{pkg.name}</div>
                    <div style={{ fontSize: 12.5, color: '#64748b' }}>{pkg.description || '—'}</div>
                  </td>
                  <td>{pkg.packageType === 'SUBSCRIPTION' ? 'Gói thời hạn' : 'Mua lẻ lượt'}</td>
                  <td style={{ fontWeight: 600, color: '#0f766e' }}>{formatVnd(pkg.priceVnd)}</td>
                  <td>
                    {pkg.isUnlimited
                      ? `Không giới hạn (${pkg.durationDays} ngày)`
                      : pkg.packageType === 'SUBSCRIPTION'
                        ? `${pkg.creditsAmount} lượt / ${pkg.durationDays} ngày`
                        : `+${pkg.creditsAmount} lượt (không hết hạn)`}
                  </td>
                  <td>
                    <button
                      type="button"
                      onClick={() => handleToggle(pkg)}
                      className={`badge ${pkg.isActive ? 'badge-active' : 'badge-inactive'}`}
                      style={{ cursor: 'pointer', border: 'none' }}
                    >
                      {pkg.isActive ? 'Đang bán' : 'Đã ngừng'}
                    </button>
                  </td>
                  <td>
                    <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 6 }}>
                      <button type="button" className="btn btn-secondary btn-sm" onClick={() => openEdit(pkg)}><Edit3 size={14} /></button>
                      <button type="button" className="btn btn-danger btn-sm" onClick={() => handleDelete(pkg)}><Trash2 size={14} /></button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {modalOpen && (
        <div className="modal-backdrop">
          <div className="modal-card" style={{ maxWidth: 540 }}>
            <div className="modal-header">
              <h2 className="modal-title">{editing ? 'Cập nhật gói cước' : 'Thêm gói cước AI mới'}</h2>
              <button type="button" className="icon-btn" onClick={() => setModalOpen(false)}><X size={18} /></button>
            </div>
            <form onSubmit={handleSubmit} className="modal-body" style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <div style={{ display: 'grid', gridTemplateColumns: '1.5fr 1fr', gap: 10 }}>
                <div className="field">
                  <label className="label">Mã gói *</label>
                  <input className="input mono" required value={form.code} onChange={(e) => setForm({ ...form, code: e.target.value.toUpperCase().replace(/[^A-Z0-9_]/g, '_') })} />
                </div>
                <div className="field">
                  <label className="label">Loại gói</label>
                  <select className="input" value={form.packageType} onChange={(e) => setForm({ ...form, packageType: e.target.value as AiPackageType })}>
                    <option value="CREDIT_PACK">Mua lẻ lượt</option>
                    <option value="SUBSCRIPTION">Gói thời hạn (Plus)</option>
                  </select>
                </div>
              </div>
              <div className="field">
                <label className="label">Tên gói *</label>
                <input className="input" required value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} />
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 10 }}>
                <div className="field">
                  <label className="label">Giá (VND)</label>
                  <input type="number" className="input" value={form.priceVnd} onChange={(e) => setForm({ ...form, priceVnd: Number(e.target.value) })} />
                </div>
                <div className="field">
                  <label className="label">Số lượt</label>
                  <input type="number" className="input" value={form.creditsAmount} onChange={(e) => setForm({ ...form, creditsAmount: Number(e.target.value) })} />
                </div>
                <div className="field">
                  <label className="label">Thời hạn (ngày)</label>
                  <input type="number" className="input" value={form.durationDays} onChange={(e) => setForm({ ...form, durationDays: Number(e.target.value) })} />
                </div>
              </div>
              <div className="field">
                <label className="label">Mô tả</label>
                <textarea className="input" rows={2} value={form.description ?? ''} onChange={(e) => setForm({ ...form, description: e.target.value })} />
              </div>
              <label style={{ display: 'flex', alignItems: 'center', gap: 8, fontSize: 13.5 }}>
                <input type="checkbox" checked={form.isUnlimited} onChange={(e) => setForm({ ...form, isUnlimited: e.target.checked })} />
                Không giới hạn lượt trong thời hạn gói
              </label>
              <div className="modal-footer" style={{ paddingLeft: 0, paddingRight: 0, paddingBottom: 0 }}>
                <button type="button" className="btn btn-secondary" onClick={() => setModalOpen(false)}>Hủy</button>
                <button type="submit" className="btn btn-primary" disabled={saving}>{saving ? 'Đang lưu...' : 'Lưu gói'}</button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
