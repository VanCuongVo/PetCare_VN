import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import {
  Ban,
  CheckCircle2,
  Edit3,
  FileCheck2,
  Plus,
  RefreshCw,
  Search,
  ShieldCheck,
  Trash2,
  X,
} from 'lucide-react';
import { ocrDocCategoriesAdminApi } from '../api/adminService';
import { ApiError } from '../api/client';
import { useToast } from '../components/ToastProvider';
import type {
  OcrDocumentCategory,
  UpsertOcrDocumentCategoryPayload,
} from '../types/api';

const DEFAULT_FORM: UpsertOcrDocumentCategoryPayload = {
  code: '',
  name: '',
  description: '',
  isAllowed: true,
  displayOrder: 10,
  isActive: true,
};

export function OcrDocCategoriesPage() {
  const toast = useToast();

  const [items, setItems] = useState<OcrDocumentCategory[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<OcrDocumentCategory | null>(null);
  const [saving, setSaving] = useState(false);
  const [form, setForm] = useState<UpsertOcrDocumentCategoryPayload>(DEFAULT_FORM);

  const loadItems = useCallback(async () => {
    setLoading(true);
    try {
      const list = await ocrDocCategoriesAdminApi.list();
      setItems(list);
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError
          ? err.message
          : 'Không thể tải danh sách phân loại ảnh OCR.',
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
    if (!q) return items;
    return items.filter(
      (item) =>
        item.code.toLowerCase().includes(q) ||
        item.name.toLowerCase().includes(q) ||
        (item.description ?? '').toLowerCase().includes(q),
    );
  }, [items, search]);

  const allowedCount = items.filter((i) => i.isAllowed && i.isActive).length;
  const blockedCount = items.filter((i) => !i.isAllowed && i.isActive).length;

  function openCreate() {
    setEditing(null);
    setForm({
      ...DEFAULT_FORM,
      displayOrder: items.length > 0 ? Math.max(...items.map((x) => x.displayOrder)) + 1 : 1,
    });
    setModalOpen(true);
  }

  function openEdit(item: OcrDocumentCategory) {
    setEditing(item);
    setForm({
      code: item.code,
      name: item.name,
      description: item.description ?? '',
      isAllowed: item.isAllowed,
      displayOrder: item.displayOrder,
      isActive: item.isActive,
    });
    setModalOpen(true);
  }

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    const payload: UpsertOcrDocumentCategoryPayload = {
      code: form.code.trim().toUpperCase(),
      name: form.name.trim(),
      description: form.description?.trim() || null,
      isAllowed: form.isAllowed,
      displayOrder: Number(form.displayOrder) || 0,
      isActive: form.isActive,
    };

    if (!payload.code || !payload.name) {
      toast.notifyError('Vui lòng nhập đầy đủ Mã và Tên phân loại ảnh.');
      return;
    }

    setSaving(true);
    try {
      if (editing) {
        await ocrDocCategoriesAdminApi.update(editing.id, payload);
        toast.notifySuccess(`Đã cập nhật "${payload.name}".`);
      } else {
        await ocrDocCategoriesAdminApi.create(payload);
        toast.notifySuccess(`Đã tạo phân loại "${payload.name}".`);
      }
      setModalOpen(false);
      await loadItems();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Lưu phân loại thất bại.',
      );
    } finally {
      setSaving(false);
    }
  }

  async function handleToggleAllowed(item: OcrDocumentCategory) {
    try {
      await ocrDocCategoriesAdminApi.toggleAllowed(item.id);
      toast.notifySuccess(
        item.isAllowed
          ? `Đã chuyển "${item.name}" sang CHẶN khi quét OCR.`
          : `Đã chuyển "${item.name}" sang CHO PHÉP quét OCR.`,
      );
      await loadItems();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể đổi quyền quét.',
      );
    }
  }

  async function handleToggleActive(item: OcrDocumentCategory) {
    try {
      await ocrDocCategoriesAdminApi.toggleActive(item.id);
      toast.notifySuccess(
        item.isActive
          ? `Đã tắt "${item.name}".`
          : `Đã bật lại "${item.name}".`,
      );
      await loadItems();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể đổi trạng thái.',
      );
    }
  }

  async function handleDelete(item: OcrDocumentCategory) {
    const confirmed = window.confirm(
      `Bạn có chắc muốn xóa phân loại ảnh "${item.name}" (${item.code})?`,
    );
    if (!confirmed) return;

    try {
      await ocrDocCategoriesAdminApi.delete(item.id);
      toast.notifySuccess(`Đã xóa "${item.name}".`);
      await loadItems();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể xóa phân loại.',
      );
    }
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
      <div className="page-header">
        <div>
          <h1 className="page-title" style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <FileCheck2 size={24} style={{ color: '#0d9488' }} />
            Phân loại ảnh OCR (AI Filter)
          </h1>
          <p className="page-subtitle">
            Quản lý danh mục các loại ảnh mà Gemini AI dùng để nhận diện, cho phép trích xuất hoặc từ chối khi người dùng gửi ảnh quét sổ tiêm.
          </p>
        </div>

        <div style={{ display: 'flex', gap: 10 }}>
          <button
            type="button"
            className="btn btn-secondary"
            onClick={loadItems}
            disabled={loading}
          >
            <RefreshCw size={16} />
            Làm mới
          </button>
          <button type="button" className="btn btn-primary" onClick={openCreate}>
            <Plus size={16} />
            Thêm loại ảnh
          </button>
        </div>
      </div>

      <div
        style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))',
          gap: 14,
        }}
      >
        <div className="card" style={{ padding: 18 }}>
          <div style={{ fontSize: 12.5, color: '#64748b', marginBottom: 4 }}>
            Tổng loại ảnh
          </div>
          <div style={{ fontSize: 26, fontWeight: 700, color: '#0f172a' }}>
            {items.length}
          </div>
        </div>
        <div className="card" style={{ padding: 18 }}>
          <div style={{ fontSize: 12.5, color: '#0f766e', marginBottom: 4, display: 'flex', alignItems: 'center', gap: 6 }}>
            <ShieldCheck size={15} /> Đang CHO PHÉP quét
          </div>
          <div style={{ fontSize: 26, fontWeight: 700, color: '#0d9488' }}>
            {allowedCount}
          </div>
        </div>
        <div className="card" style={{ padding: 18 }}>
          <div style={{ fontSize: 12.5, color: '#b91c1c', marginBottom: 4, display: 'flex', alignItems: 'center', gap: 6 }}>
            <Ban size={15} /> Đang CHẶN / Từ chối
          </div>
          <div style={{ fontSize: 26, fontWeight: 700, color: '#dc2626' }}>
            {blockedCount}
          </div>
        </div>
      </div>

      <div className="card" style={{ padding: 18 }}>
        <div
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            gap: 12,
            marginBottom: 16,
            flexWrap: 'wrap',
          }}
        >
          <div style={{ position: 'relative', minWidth: 260, flex: '1 1 300px', maxWidth: 420 }}>
            <Search
              size={16}
              style={{
                position: 'absolute',
                left: 12,
                top: '50%',
                transform: 'translateY(-50%)',
                color: '#94a3b8',
              }}
            />
            <input
              type="text"
              className="input"
              placeholder="Tìm theo mã, tên hoặc mô tả hướng dẫn AI..."
              style={{ paddingLeft: 36, width: '100%' }}
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
          </div>
          <div style={{ fontSize: 13, color: '#64748b' }}>
            AI chỉ dùng các dòng đang <strong>Hoạt động</strong> để lọc & phân tích.
          </div>
        </div>

        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th style={{ width: 64 }}>Thứ tự</th>
                <th>Mã (Code)</th>
                <th>Tên loại ảnh</th>
                <th>Mô tả hướng dẫn AI</th>
                <th style={{ width: 150 }}>Quyền quét OCR</th>
                <th style={{ width: 120 }}>Trạng thái</th>
                <th style={{ width: 150, textAlign: 'right' }}>Thao tác</th>
              </tr>
            </thead>
            <tbody>
              {loading && items.length === 0 ? (
                <tr>
                  <td colSpan={7} style={{ textAlign: 'center', padding: 32, color: '#64748b' }}>
                    Đang tải danh sách phân loại ảnh OCR...
                  </td>
                </tr>
              ) : filtered.length === 0 ? (
                <tr>
                  <td colSpan={7} style={{ textAlign: 'center', padding: 32, color: '#64748b' }}>
                    Chưa có phân loại ảnh nào khớp bộ lọc.
                  </td>
                </tr>
              ) : (
                filtered.map((item) => (
                  <tr key={item.id}>
                    <td className="mono">{item.displayOrder}</td>
                    <td>
                      <span className="mono" style={{ fontWeight: 600, fontSize: 12.5 }}>
                        {item.code}
                      </span>
                    </td>
                    <td style={{ fontWeight: 600, color: '#0f172a' }}>{item.name}</td>
                    <td style={{ color: '#475569', fontSize: 13, maxWidth: 340 }}>
                      {item.description || '—'}
                    </td>
                    <td>
                      <button
                        type="button"
                        onClick={() => handleToggleAllowed(item)}
                        className={`badge ${item.isAllowed ? 'badge-active' : 'badge-inactive'}`}
                        style={{
                          cursor: 'pointer',
                          border: 'none',
                          display: 'inline-flex',
                          alignItems: 'center',
                          gap: 5,
                        }}
                        title="Bấm để chuyển đổi Cho phép / Chặn"
                      >
                        {item.isAllowed ? <CheckCircle2 size={13} /> : <Ban size={13} />}
                        {item.isAllowed ? 'Cho phép' : 'Chặn'}
                      </button>
                    </td>
                    <td>
                      <button
                        type="button"
                        onClick={() => handleToggleActive(item)}
                        className={`badge ${item.isActive ? 'badge-active' : 'badge-inactive'}`}
                        style={{ cursor: 'pointer', border: 'none' }}
                        title="Bấm để bật / tắt"
                      >
                        {item.isActive ? 'Hoạt động' : 'Đã tắt'}
                      </button>
                    </td>
                    <td>
                      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 6 }}>
                        <button
                          type="button"
                          className="btn btn-secondary btn-sm"
                          onClick={() => openEdit(item)}
                          title="Chỉnh sửa"
                        >
                          <Edit3 size={14} />
                        </button>
                        <button
                          type="button"
                          className="btn btn-danger btn-sm"
                          onClick={() => handleDelete(item)}
                          title="Xóa"
                        >
                          <Trash2 size={14} />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {modalOpen && (
        <div className="modal-backdrop">
          <div className="modal-card" style={{ maxWidth: 540 }}>
            <div className="modal-header">
              <h2 className="modal-title">
                {editing ? 'Cập nhật phân loại ảnh OCR' : 'Thêm phân loại ảnh OCR mới'}
              </h2>
              <button
                type="button"
                className="icon-btn"
                onClick={() => setModalOpen(false)}
              >
                <X size={18} />
              </button>
            </div>

            <form onSubmit={handleSubmit} className="modal-body" style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              <div style={{ display: 'grid', gridTemplateColumns: '2fr 1fr', gap: 12 }}>
                <div className="field">
                  <label className="label">Mã phân loại (Code) *</label>
                  <input
                    type="text"
                    className="input mono"
                    placeholder="VD: VACCINATION_BOOKLET"
                    value={form.code}
                    onChange={(e) =>
                      setForm((prev) => ({
                        ...prev,
                        code: e.target.value.toUpperCase().replace(/[^A-Z0-9_]/g, '_'),
                      }))
                    }
                    required
                  />
                </div>

                <div className="field">
                  <label className="label">Thứ tự</label>
                  <input
                    type="number"
                    className="input"
                    value={form.displayOrder}
                    onChange={(e) =>
                      setForm((prev) => ({
                        ...prev,
                        displayOrder: Number(e.target.value),
                      }))
                    }
                  />
                </div>
              </div>

              <div className="field">
                <label className="label">Tên hiển thị *</label>
                <input
                  type="text"
                  className="input"
                  placeholder="VD: Sổ tiêm phòng thú cưng"
                  value={form.name}
                  onChange={(e) => setForm((prev) => ({ ...prev, name: e.target.value }))}
                  required
                />
              </div>

              <div className="field">
                <label className="label">Mô tả hướng dẫn AI nhận diện</label>
                <textarea
                  className="input"
                  rows={3}
                  placeholder="Mô tả dấu hiệu để Gemini AI biết ảnh nào thuộc loại này..."
                  value={form.description ?? ''}
                  onChange={(e) =>
                    setForm((prev) => ({ ...prev, description: e.target.value }))
                  }
                />
              </div>

              <div style={{ display: 'flex', gap: 20, flexWrap: 'wrap', paddingTop: 4 }}>
                <label style={{ display: 'flex', alignItems: 'center', gap: 8, cursor: 'pointer', fontSize: 13.5 }}>
                  <input
                    type="checkbox"
                    checked={form.isAllowed}
                    onChange={(e) =>
                      setForm((prev) => ({ ...prev, isAllowed: e.target.checked }))
                    }
                  />
                  Cho phép AI trích xuất hồ sơ (bỏ chọn để <strong>Chặn</strong>)
                </label>

                <label style={{ display: 'flex', alignItems: 'center', gap: 8, cursor: 'pointer', fontSize: 13.5 }}>
                  <input
                    type="checkbox"
                    checked={form.isActive}
                    onChange={(e) =>
                      setForm((prev) => ({ ...prev, isActive: e.target.checked }))
                    }
                  />
                  Đang hoạt động
                </label>
              </div>

              <div className="modal-footer" style={{ paddingLeft: 0, paddingRight: 0, paddingBottom: 0 }}>
                <button
                  type="button"
                  className="btn btn-secondary"
                  onClick={() => setModalOpen(false)}
                >
                  Hủy
                </button>
                <button type="submit" className="btn btn-primary" disabled={saving}>
                  {saving ? 'Đang lưu...' : editing ? 'Lưu thay đổi' : 'Tạo phân loại'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
