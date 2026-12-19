import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import {
  AlertTriangle,
  Edit3,
  Plus,
  Search,
  Trash2,
  X,
} from 'lucide-react';
import { toxicityAdminApi } from '../api/adminService';
import { ApiError } from '../api/client';
import { useToast } from '../components/ToastProvider';
import type {
  ToxicityCategory,
  ToxicityItem,
  ToxicityRiskLevel,
  UpsertToxicityItemPayload,
} from '../types/api';

const DEFAULT_FORM: UpsertToxicityItemPayload = {
  code: '',
  nameVi: '',
  nameEn: '',
  aliases: '',
  category: 'FOOD',
  dogRiskLevel: 'TOXIC',
  catRiskLevel: 'TOXIC',
  summary: '',
  toxicMechanism: '',
  symptoms: '',
  firstAidSteps: '',
  displayOrder: 10,
  isActive: true,
};

function RiskBadge({ level }: { level: ToxicityRiskLevel }) {
  const styles: Record<ToxicityRiskLevel, { bg: string; color: string; label: string }> = {
    SAFE: { bg: '#dcfce7', color: '#15803d', label: 'An toàn' },
    CAUTION: { bg: '#fef3c7', color: '#b45309', label: 'Hạn chế' },
    TOXIC: { bg: '#fee2e2', color: '#dc2626', label: 'Độc hại' },
  };
  const s = styles[level] ?? styles.CAUTION;
  return (
    <span
      style={{
        display: 'inline-block',
        padding: '3px 9px',
        borderRadius: 999,
        fontSize: 12,
        fontWeight: 600,
        background: s.bg,
        color: s.color,
      }}
    >
      {s.label}
    </span>
  );
}

export function ToxicityItemsPage() {
  const toast = useToast();
  const [items, setItems] = useState<ToxicityItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [catFilter, setCatFilter] = useState<'ALL' | ToxicityCategory>('ALL');
  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<ToxicityItem | null>(null);
  const [saving, setSaving] = useState(false);
  const [form, setForm] = useState<UpsertToxicityItemPayload>(DEFAULT_FORM);

  const loadItems = useCallback(async () => {
    setLoading(true);
    try {
      const list = await toxicityAdminApi.list();
      setItems(list);
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể tải danh mục độc hại.',
      );
    } finally {
      setLoading(false);
    }
  }, [toast]);

  useEffect(() => {
    loadItems();
  }, [loadItems]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return items.filter((item) => {
      if (catFilter !== 'ALL' && item.category !== catFilter) return false;
      if (!q) return true;
      return (
        item.code.toLowerCase().includes(q) ||
        item.nameVi.toLowerCase().includes(q) ||
        item.nameEn.toLowerCase().includes(q) ||
        (item.aliases ?? '').toLowerCase().includes(q)
      );
    });
  }, [items, search, catFilter]);

  function openCreate() {
    setEditing(null);
    setForm({
      ...DEFAULT_FORM,
      displayOrder: items.length > 0 ? Math.max(...items.map((x) => x.displayOrder)) + 1 : 1,
    });
    setModalOpen(true);
  }

  function openEdit(item: ToxicityItem) {
    setEditing(item);
    setForm({
      code: item.code,
      nameVi: item.nameVi,
      nameEn: item.nameEn,
      aliases: item.aliases ?? '',
      category: item.category,
      dogRiskLevel: item.dogRiskLevel,
      catRiskLevel: item.catRiskLevel,
      summary: item.summary,
      toxicMechanism: item.toxicMechanism ?? '',
      symptoms: item.symptoms ?? '',
      firstAidSteps: item.firstAidSteps ?? '',
      displayOrder: item.displayOrder,
      isActive: item.isActive,
    });
    setModalOpen(true);
  }

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setSaving(true);
    try {
      const payload: UpsertToxicityItemPayload = {
        ...form,
        code: form.code.trim().toUpperCase(),
        nameVi: form.nameVi.trim(),
        nameEn: form.nameEn.trim(),
        aliases: form.aliases?.trim() || null,
        summary: form.summary.trim(),
        toxicMechanism: form.toxicMechanism?.trim() || null,
        symptoms: form.symptoms?.trim() || null,
        firstAidSteps: form.firstAidSteps?.trim() || null,
        displayOrder: Number(form.displayOrder) || 0,
      };
      if (editing) {
        await toxicityAdminApi.update(editing.id, payload);
        toast.notifySuccess(`Đã cập nhật "${payload.nameVi}" (tự tăng phiên bản đồng bộ Offline).`);
      } else {
        await toxicityAdminApi.create(payload);
        toast.notifySuccess(`Đã thêm "${payload.nameVi}" (tự tăng phiên bản đồng bộ Offline).`);
      }
      setModalOpen(false);
      await loadItems();
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Lưu thất bại.');
    } finally {
      setSaving(false);
    }
  }

  async function handleToggle(item: ToxicityItem) {
    try {
      await toxicityAdminApi.toggleActive(item.id);
      toast.notifySuccess(item.isActive ? `Đã tắt "${item.nameVi}".` : `Đã bật "${item.nameVi}".`);
      await loadItems();
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Không thể đổi trạng thái.');
    }
  }

  async function handleDelete(item: ToxicityItem) {
    if (!window.confirm(`Xóa "${item.nameVi}" khỏi danh mục tra cứu?`)) return;
    try {
      await toxicityAdminApi.delete(item.id);
      toast.notifySuccess(`Đã xóa "${item.nameVi}".`);
      await loadItems();
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Xóa thất bại.');
    }
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
      <div className="page-header">
        <div>
          <h1 className="page-title" style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <AlertTriangle size={24} style={{ color: '#dc2626' }} />
            Thực phẩm & Cây trồng độc hại
          </h1>
          <p className="page-subtitle">
            Mỗi thay đổi tại đây sẽ tự động tăng <code>TOXICITY_DATA_VERSION</code> để ứng dụng Mobile đồng bộ về bộ nhớ Offline.
          </p>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          <button type="button" className="btn btn-primary" onClick={openCreate}>
            <Plus size={16} /> Thêm mục mới
          </button>
        </div>
      </div>

      <div className="card" style={{ padding: 18 }}>
        <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap', marginBottom: 16 }}>
          <div style={{ position: 'relative', flex: '1 1 260px', maxWidth: 380 }}>
            <Search size={16} style={{ position: 'absolute', left: 12, top: '50%', transform: 'translateY(-50%)', color: '#94a3b8' }} />
            <input
              type="text"
              className="input"
              placeholder="Tìm tên VN, EN hoặc từ khóa phụ..."
              style={{ paddingLeft: 36, width: '100%' }}
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
          </div>
          <select
            className="input"
            value={catFilter}
            onChange={(e) => setCatFilter(e.target.value as 'ALL' | ToxicityCategory)}
          >
            <option value="ALL">Tất cả nhóm ({items.length})</option>
            <option value="FOOD">Thực phẩm</option>
            <option value="PLANT">Cây trồng</option>
            <option value="OTHER">Khác</option>
          </select>
        </div>

        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Mã</th>
                <th>Tên tiếng Việt / Anh</th>
                <th>Nhóm</th>
                <th>Chó</th>
                <th>Mèo</th>
                <th>Trạng thái</th>
                <th style={{ textAlign: 'right' }}>Thao tác</th>
              </tr>
            </thead>
            <tbody>
              {filtered.map((item) => (
                <tr key={item.id}>
                  <td className="mono" style={{ fontWeight: 600, fontSize: 12.5 }}>{item.code}</td>
                  <td>
                    <div style={{ fontWeight: 600, color: '#0f172a' }}>{item.nameVi}</div>
                    <div style={{ fontSize: 12.5, color: '#64748b' }}>{item.nameEn}</div>
                  </td>
                  <td>{item.category === 'PLANT' ? 'Cây trồng' : item.category === 'FOOD' ? 'Thực phẩm' : 'Khác'}</td>
                  <td><RiskBadge level={item.dogRiskLevel} /></td>
                  <td><RiskBadge level={item.catRiskLevel} /></td>
                  <td>
                    <button
                      type="button"
                      onClick={() => handleToggle(item)}
                      className={`badge ${item.isActive ? 'badge-active' : 'badge-inactive'}`}
                      style={{ cursor: 'pointer', border: 'none' }}
                    >
                      {item.isActive ? 'Hoạt động' : 'Đã tắt'}
                    </button>
                  </td>
                  <td>
                    <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 6 }}>
                      <button type="button" className="btn btn-secondary btn-sm" onClick={() => openEdit(item)}>
                        <Edit3 size={14} />
                      </button>
                      <button type="button" className="btn btn-danger btn-sm" onClick={() => handleDelete(item)}>
                        <Trash2 size={14} />
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
              {!loading && filtered.length === 0 && (
                <tr>
                  <td colSpan={7} style={{ textAlign: 'center', padding: 32, color: '#64748b' }}>
                    Không tìm thấy mục nào.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {modalOpen && (
        <div className="modal-backdrop">
          <div className="modal-card" style={{ maxWidth: 640, maxHeight: '90vh', overflowY: 'auto' }}>
            <div className="modal-header">
              <h2 className="modal-title">{editing ? 'Sửa mục tra cứu' : 'Thêm thực phẩm / cây trồng'}</h2>
              <button type="button" className="icon-btn" onClick={() => setModalOpen(false)}><X size={18} /></button>
            </div>
            <form onSubmit={handleSubmit} className="modal-body" style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <div style={{ display: 'grid', gridTemplateColumns: '1.5fr 1fr 0.7fr', gap: 10 }}>
                <div className="field">
                  <label className="label">Mã (Code) *</label>
                  <input className="input mono" required value={form.code} onChange={(e) => setForm({ ...form, code: e.target.value.toUpperCase().replace(/[^A-Z0-9_]/g, '_') })} />
                </div>
                <div className="field">
                  <label className="label">Nhóm</label>
                  <select className="input" value={form.category} onChange={(e) => setForm({ ...form, category: e.target.value as ToxicityCategory })}>
                    <option value="FOOD">Thực phẩm</option>
                    <option value="PLANT">Cây trồng</option>
                    <option value="OTHER">Khác</option>
                  </select>
                </div>
                <div className="field">
                  <label className="label">Thứ tự</label>
                  <input type="number" className="input" value={form.displayOrder} onChange={(e) => setForm({ ...form, displayOrder: Number(e.target.value) })} />
                </div>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
                <div className="field">
                  <label className="label">Tên tiếng Việt *</label>
                  <input className="input" required value={form.nameVi} onChange={(e) => setForm({ ...form, nameVi: e.target.value })} />
                </div>
                <div className="field">
                  <label className="label">Tên tiếng Anh *</label>
                  <input className="input" required value={form.nameEn} onChange={(e) => setForm({ ...form, nameEn: e.target.value })} />
                </div>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
                <div className="field">
                  <label className="label">Mức độ với Chó</label>
                  <select className="input" value={form.dogRiskLevel} onChange={(e) => setForm({ ...form, dogRiskLevel: e.target.value as ToxicityRiskLevel })}>
                    <option value="SAFE">An toàn</option>
                    <option value="CAUTION">Hạn chế</option>
                    <option value="TOXIC">Độc hại</option>
                  </select>
                </div>
                <div className="field">
                  <label className="label">Mức độ với Mèo</label>
                  <select className="input" value={form.catRiskLevel} onChange={(e) => setForm({ ...form, catRiskLevel: e.target.value as ToxicityRiskLevel })}>
                    <option value="SAFE">An toàn</option>
                    <option value="CAUTION">Hạn chế</option>
                    <option value="TOXIC">Độc hại</option>
                  </select>
                </div>
              </div>

              <div className="field">
                <label className="label">Từ khóa tìm kiếm phụ (aliases, cách nhau dấu phẩy)</label>
                <input className="input" value={form.aliases ?? ''} onChange={(e) => setForm({ ...form, aliases: e.target.value })} placeholder="vd: nho tuoi, nho kho, grape, raisin" />
              </div>

              <div className="field">
                <label className="label">Giải thích ngắn *</label>
                <textarea className="input" rows={2} required value={form.summary} onChange={(e) => setForm({ ...form, summary: e.target.value })} />
              </div>

              <div className="field">
                <label className="label">Triệu chứng thường gặp</label>
                <textarea className="input" rows={2} value={form.symptoms ?? ''} onChange={(e) => setForm({ ...form, symptoms: e.target.value })} />
              </div>

              <div className="field">
                <label className="label">Hướng dẫn xử trí ban đầu</label>
                <textarea className="input" rows={3} value={form.firstAidSteps ?? ''} onChange={(e) => setForm({ ...form, firstAidSteps: e.target.value })} />
              </div>

              <div className="modal-footer" style={{ paddingLeft: 0, paddingRight: 0, paddingBottom: 0 }}>
                <button type="button" className="btn btn-secondary" onClick={() => setModalOpen(false)}>Hủy</button>
                <button type="submit" className="btn btn-primary" disabled={saving}>{saving ? 'Đang lưu...' : 'Lưu thay đổi'}</button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
