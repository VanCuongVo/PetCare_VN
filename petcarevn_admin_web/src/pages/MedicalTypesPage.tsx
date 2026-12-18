import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import {
  Edit3,
  Plus,
  Power,
  RefreshCw,
  Search,
  Trash2,
  X,
} from 'lucide-react';
import { catalogAdminApi } from '../api/adminService';
import { ApiError } from '../api/client';
import { useToast } from '../components/ToastProvider';
import type {
  MedicalRecordType,
  UpsertMedicalRecordTypePayload,
} from '../types/api';

const PRESET_COLORS = [
  '#0D9488',
  '#0284C7',
  '#10B981',
  '#F59E0B',
  '#EF4444',
  '#8B5CF6',
  '#EC4899',
  '#475569',
];

export function MedicalTypesPage() {
  const toast = useToast();

  const [items, setItems] = useState<MedicalRecordType[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('ALL');

  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<MedicalRecordType | null>(null);
  const [saving, setSaving] = useState(false);
  const [form, setForm] = useState<UpsertMedicalRecordTypePayload>({
    code: '',
    name: '',
    colorHex: '#0D9488',
    iconUrl: '',
    displayOrder: 1,
    status: 'Active',
  });

  const loadTypes = useCallback(async () => {
    setLoading(true);
    try {
      const list = await catalogAdminApi.listMedicalRecordTypes();
      setItems(
        [...list].sort(
          (a, b) => a.displayOrder - b.displayOrder || a.name.localeCompare(b.name),
        ),
      );
    } catch (err) {
      toast.notifyError(
        err instanceof Error
          ? err.message
          : 'Không tải được danh mục Phân loại mốc y tế.',
      );
    } finally {
      setLoading(false);
    }
  }, [toast]);

  useEffect(() => {
    loadTypes();
  }, [loadTypes]);

  const filtered = useMemo(() => {
    return items.filter((item) => {
      const matchSearch =
        !search.trim() ||
        item.name.toLowerCase().includes(search.toLowerCase()) ||
        item.code.toLowerCase().includes(search.toLowerCase());
      const matchStatus =
        statusFilter === 'ALL' ||
        item.status.toLowerCase() === statusFilter.toLowerCase();
      return matchSearch && matchStatus;
    });
  }, [items, search, statusFilter]);

  const openCreate = () => {
    setEditing(null);
    setForm({
      code: '',
      name: '',
      colorHex: '#0D9488',
      iconUrl: '',
      displayOrder: items.length + 1,
      status: 'Active',
    });
    setModalOpen(true);
  };

  const openEdit = (item: MedicalRecordType) => {
    setEditing(item);
    setForm({
      code: item.code,
      name: item.name,
      colorHex: item.colorHex || '#0D9488',
      iconUrl: item.iconUrl || '',
      displayOrder: item.displayOrder,
      status: item.status,
    });
    setModalOpen(true);
  };

  const handleSave = async (e: FormEvent) => {
    e.preventDefault();
    setSaving(true);
    try {
      const payload: UpsertMedicalRecordTypePayload = {
        code: form.code.trim().toUpperCase(),
        name: form.name.trim(),
        colorHex: form.colorHex?.trim() || '#0D9488',
        iconUrl: form.iconUrl?.trim() ? form.iconUrl.trim() : null,
        displayOrder: Number(form.displayOrder) || 0,
        status: form.status || 'Active',
      };
      if (editing) {
        await catalogAdminApi.updateMedicalRecordType(editing.id, payload);
        toast.notifySuccess(`Đã cập nhật loại mốc y tế "${payload.name}".`);
      } else {
        await catalogAdminApi.createMedicalRecordType(payload);
        toast.notifySuccess(`Đã thêm loại mốc y tế "${payload.name}".`);
      }
      setModalOpen(false);
      await loadTypes();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError
          ? err.message
          : 'Không thể lưu Phân loại mốc y tế.',
      );
    } finally {
      setSaving(false);
    }
  };

  const handleToggleStatus = async (item: MedicalRecordType) => {
    const nextStatus =
      item.status.toLowerCase() === 'active' ? 'Inactive' : 'Active';
    try {
      await catalogAdminApi.updateMedicalRecordTypeStatus(item.id, nextStatus);
      toast.notifySuccess(
        `Đã đổi trạng thái "${item.name}" sang ${nextStatus}.`,
      );
      await loadTypes();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError
          ? err.message
          : 'Không thể đổi trạng thái Phân loại mốc y tế.',
      );
    }
  };

  const handleDelete = async (item: MedicalRecordType) => {
    if (
      !window.confirm(
        `Bạn có chắc chắn muốn xóa phân loại mốc y tế "${item.name}" (${item.code})?`,
      )
    ) {
      return;
    }
    try {
      await catalogAdminApi.deleteMedicalRecordType(item.id);
      toast.notifySuccess(`Đã xóa phân loại "${item.name}".`);
      await loadTypes();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError
          ? err.message
          : 'Không thể xóa phân loại mốc y tế này.',
      );
    }
  };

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
            Quản lý Phân loại Mốc Y tế (MedicalRecordTypes)
          </h1>
          <p style={{ margin: 0, fontSize: 13.5, color: 'var(--text-muted)' }}>
            Quản lý động các loại hồ sơ (Tiêm phòng, Tẩy giun, Khám bệnh, Phẫu
            thuật, Xét nghiệm...) kèm mã màu hiển thị trên Mobile & Gemini OCR.
          </p>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          <button
            type="button"
            className="btn btn-outline"
            onClick={loadTypes}
            disabled={loading}
          >
            <RefreshCw size={15} /> Tải lại
          </button>
          <button type="button" className="btn btn-primary" onClick={openCreate}>
            <Plus size={16} /> Thêm Phân loại mới
          </button>
        </div>
      </div>

      <div className="card">
        <div
          className="card-pad"
          style={{
            borderBottom: '1px solid var(--border)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: 12,
            flexWrap: 'wrap',
          }}
        >
          <div style={{ position: 'relative', width: 320 }}>
            <Search
              size={15}
              style={{
                position: 'absolute',
                left: 11,
                top: 11,
                color: 'var(--text-muted)',
              }}
            />
            <input
              type="text"
              className="input"
              style={{ paddingLeft: 34, fontSize: 13.5 }}
              placeholder="Tìm tên hoặc mã (VACCINE, SURGERY...)"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <span style={{ fontSize: 13, color: 'var(--text-muted)' }}>
              Trạng thái:
            </span>
            <select
              className="select"
              style={{ width: 150 }}
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
            >
              <option value="ALL">Tất cả ({items.length})</option>
              <option value="Active">Active</option>
              <option value="Inactive">Inactive</option>
            </select>
          </div>
        </div>

        {filtered.length === 0 ? (
          <div className="empty-box">
            <img src="/images/petcare_vet_clinic.jpg" alt="Medical Types" />
            <div style={{ fontWeight: 600, color: 'var(--text-secondary)' }}>
              {loading
                ? 'Đang tải danh sách Phân loại mốc y tế...'
                : 'Chưa có Phân loại mốc y tế nào'}
            </div>
            <div style={{ fontSize: 13, marginTop: 4 }}>
              Nhấn "Thêm Phân loại mới" để khai báo danh mục y tế cho toàn hệ thống.
            </div>
          </div>
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Thứ tự</th>
                  <th>Mã (Code)</th>
                  <th>Tên hiển thị</th>
                  <th>Nhãn màu trên App</th>
                  <th>Trạng thái</th>
                  <th style={{ textAlign: 'right' }}>Thao tác</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map((item) => {
                  const color = item.colorHex || '#0D9488';
                  const isActive = item.status.toLowerCase() === 'active';
                  return (
                    <tr key={item.id}>
                      <td className="mono" style={{ width: 80 }}>
                        #{item.displayOrder}
                      </td>
                      <td>
                        <code
                          className="mono"
                          style={{
                            background: 'var(--bg-subtle)',
                            padding: '3px 8px',
                            borderRadius: 6,
                            border: '1px solid var(--border)',
                            fontSize: 12.5,
                          }}
                        >
                          {item.code}
                        </code>
                      </td>
                      <td style={{ fontWeight: 600 }}>{item.name}</td>
                      <td>
                        <span
                          style={{
                            display: 'inline-flex',
                            alignItems: 'center',
                            gap: 7,
                            padding: '4px 11px',
                            borderRadius: 999,
                            background: `${color}18`,
                            color,
                            border: `1px solid ${color}40`,
                            fontWeight: 600,
                            fontSize: 12.5,
                          }}
                        >
                          <span
                            style={{
                              width: 9,
                              height: 9,
                              borderRadius: '50%',
                              background: color,
                            }}
                          />
                          {item.name} ({color})
                        </span>
                      </td>
                      <td>
                        <span
                          className={`badge ${
                            isActive ? 'badge-active' : 'badge-inactive'
                          }`}
                        >
                          {item.status}
                        </span>
                      </td>
                      <td style={{ textAlign: 'right' }}>
                        <div
                          style={{
                            display: 'inline-flex',
                            gap: 6,
                            justifyContent: 'flex-end',
                          }}
                        >
                          <button
                            type="button"
                            className="btn-icon"
                            title="Sửa phân loại"
                            onClick={() => openEdit(item)}
                          >
                            <Edit3 size={15} />
                          </button>
                          <button
                            type="button"
                            className="btn-icon"
                            title={
                              isActive
                                ? 'Chuyển sang Inactive'
                                : 'Chuyển sang Active'
                            }
                            onClick={() => handleToggleStatus(item)}
                          >
                            <Power size={15} />
                          </button>
                          <button
                            type="button"
                            className="btn-icon"
                            style={{ color: 'var(--danger)' }}
                            title="Xóa phân loại"
                            onClick={() => handleDelete(item)}
                          >
                            <Trash2 size={15} />
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {/* Upsert Modal */}
      {modalOpen && (
        <div className="modal-backdrop">
          <div className="modal-card">
            <div className="modal-header">
              <h3 style={{ margin: 0, fontSize: 18 }}>
                {editing
                  ? `Chỉnh sửa "${editing.name}"`
                  : 'Thêm Phân loại Mốc Y tế mới'}
              </h3>
              <button
                type="button"
                className="btn-icon"
                onClick={() => setModalOpen(false)}
              >
                <X size={16} />
              </button>
            </div>

            <form onSubmit={handleSave}>
              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: '1fr 1.4fr',
                  gap: 12,
                }}
              >
                <div className="field">
                  <label>Mã định danh (Code)</label>
                  <input
                    type="text"
                    className="input mono"
                    placeholder="VACCINE, SURGERY..."
                    value={form.code}
                    onChange={(e) =>
                      setForm({ ...form, code: e.target.value.toUpperCase() })
                    }
                    required
                  />
                </div>
                <div className="field">
                  <label>Tên hiển thị</label>
                  <input
                    type="text"
                    className="input"
                    placeholder="Tiêm phòng, Phẫu thuật..."
                    value={form.name}
                    onChange={(e) => setForm({ ...form, name: e.target.value })}
                    required
                  />
                </div>
              </div>

              <div className="field">
                <label>Màu sắc nhận diện (Color Hex)</label>
                <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                  <input
                    type="color"
                    value={form.colorHex || '#0D9488'}
                    onChange={(e) =>
                      setForm({ ...form, colorHex: e.target.value.toUpperCase() })
                    }
                    style={{
                      width: 44,
                      height: 38,
                      padding: 2,
                      borderRadius: 8,
                      border: '1px solid var(--border-strong)',
                      cursor: 'pointer',
                    }}
                  />
                  <input
                    type="text"
                    className="input mono"
                    value={form.colorHex || ''}
                    onChange={(e) =>
                      setForm({ ...form, colorHex: e.target.value })
                    }
                    placeholder="#0D9488"
                  />
                </div>
                <div
                  style={{
                    display: 'flex',
                    gap: 8,
                    marginTop: 6,
                    flexWrap: 'wrap',
                  }}
                >
                  {PRESET_COLORS.map((hex) => (
                    <button
                      key={hex}
                      type="button"
                      onClick={() => setForm({ ...form, colorHex: hex })}
                      style={{
                        width: 24,
                        height: 24,
                        borderRadius: '50%',
                        background: hex,
                        border:
                          form.colorHex?.toUpperCase() === hex
                            ? '3px solid #0f172a'
                            : '2px solid #ffffff',
                        boxShadow: '0 0 0 1px var(--border-strong)',
                        cursor: 'pointer',
                      }}
                      title={hex}
                    />
                  ))}
                </div>
              </div>

              <div className="field">
                <label>Icon URL (không bắt buộc)</label>
                <input
                  type="text"
                  className="input"
                  placeholder="https://... hoặc /uploads/icons/vaccine.svg"
                  value={form.iconUrl || ''}
                  onChange={(e) =>
                    setForm({ ...form, iconUrl: e.target.value })
                  }
                />
              </div>

              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: '1fr 1fr',
                  gap: 12,
                }}
              >
                <div className="field">
                  <label>Thứ tự hiển thị</label>
                  <input
                    type="number"
                    className="input mono"
                    min={0}
                    value={form.displayOrder}
                    onChange={(e) =>
                      setForm({
                        ...form,
                        displayOrder: Number(e.target.value),
                      })
                    }
                  />
                </div>
                <div className="field">
                  <label>Trạng thái</label>
                  <select
                    className="select"
                    value={form.status}
                    onChange={(e) =>
                      setForm({ ...form, status: e.target.value })
                    }
                  >
                    <option value="Active">Active (Đang sử dụng)</option>
                    <option value="Inactive">Inactive (Tạm ẩn)</option>
                  </select>
                </div>
              </div>

              <div className="modal-actions">
                <button
                  type="button"
                  className="btn btn-outline"
                  onClick={() => setModalOpen(false)}
                >
                  Hủy
                </button>
                <button
                  type="submit"
                  className="btn btn-primary"
                  disabled={saving}
                >
                  {saving ? 'Đang lưu...' : 'Lưu Phân loại'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
