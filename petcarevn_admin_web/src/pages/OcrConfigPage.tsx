import { useCallback, useEffect, useState, type FormEvent } from 'react';
import {
  CheckCircle2,
  Cpu,
  Edit3,
  KeyRound,
  Plus,
  RefreshCw,
  ScanLine,
  Sliders,
  Trash2,
  X,
} from 'lucide-react';
import { ocrConfigAdminApi } from '../api/adminService';
import { ApiError } from '../api/client';
import { useToast } from '../components/ToastProvider';
import type {
  OcrConfiguration,
  UpsertOcrConfigurationPayload,
} from '../types/api';

const PRESET_MODELS = [
  'gemini-3.5-flash-lite',
  'gemini-3.5-flash',
  'gemini-2.5-pro',
];

const DEFAULT_FORM: UpsertOcrConfigurationPayload = {
  name: '',
  provider: 'Gemini',
  model: 'gemini-3.5-flash-lite',
  apiKey: '',
  clearApiKey: false,
  temperature: 0.1,
  confidenceThreshold: 0.75,
  lowConfidenceThreshold: 0.5,
  maxImageSizeMb: 5,
  maxItemsPerScan: 15,
  timeoutSeconds: 30,
  customPromptNotes: '',
  isActive: false,
};

export function OcrConfigPage() {
  const toast = useToast();

  const [configs, setConfigs] = useState<OcrConfiguration[]>([]);
  const [loading, setLoading] = useState(true);
  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<OcrConfiguration | null>(null);
  const [saving, setSaving] = useState(false);
  const [form, setForm] = useState<UpsertOcrConfigurationPayload>(DEFAULT_FORM);

  const loadConfigs = useCallback(async () => {
    setLoading(true);
    try {
      const list = await ocrConfigAdminApi.list();
      setConfigs(list);
    } catch (err) {
      toast.notifyError(
        err instanceof Error
          ? err.message
          : 'Không tải được danh sách cấu hình OCR.',
      );
    } finally {
      setLoading(false);
    }
  }, [toast]);

  useEffect(() => {
    loadConfigs();
  }, [loadConfigs]);

  const activeConfig = configs.find((c) => c.isActive) || null;

  const openCreate = () => {
    setEditing(null);
    setForm({ ...DEFAULT_FORM, isActive: configs.length === 0 });
    setModalOpen(true);
  };

  const openEdit = (cfg: OcrConfiguration) => {
    setEditing(cfg);
    setForm({
      name: cfg.name,
      provider: cfg.provider,
      model: cfg.model,
      apiKey: '',
      clearApiKey: false,
      temperature: cfg.temperature,
      confidenceThreshold: cfg.confidenceThreshold,
      lowConfidenceThreshold: cfg.lowConfidenceThreshold,
      maxImageSizeMb: cfg.maxImageSizeMb,
      maxItemsPerScan: cfg.maxItemsPerScan,
      timeoutSeconds: cfg.timeoutSeconds,
      customPromptNotes: cfg.customPromptNotes || '',
      isActive: cfg.isActive,
    });
    setModalOpen(true);
  };

  const handleSave = async (e: FormEvent) => {
    e.preventDefault();
    if (form.lowConfidenceThreshold > form.confidenceThreshold) {
      toast.notifyError(
        'Ngưỡng cảnh báo thấp không được lớn hơn ngưỡng độ tin cậy tối thiểu.',
      );
      return;
    }

    setSaving(true);
    try {
      const payload: UpsertOcrConfigurationPayload = {
        ...form,
        name: form.name.trim(),
        provider: form.provider.trim() || 'Gemini',
        model: form.model.trim(),
        apiKey: form.apiKey?.trim() ? form.apiKey.trim() : null,
        customPromptNotes: form.customPromptNotes?.trim()
          ? form.customPromptNotes.trim()
          : null,
      };
      if (editing) {
        await ocrConfigAdminApi.update(editing.id, payload);
        toast.notifySuccess(`Đã cập nhật cấu hình "${payload.name}".`);
      } else {
        await ocrConfigAdminApi.create(payload);
        toast.notifySuccess(`Đã tạo cấu hình OCR "${payload.name}".`);
      }
      setModalOpen(false);
      await loadConfigs();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể lưu cấu hình OCR.',
      );
    } finally {
      setSaving(false);
    }
  };

  const handleActivate = async (cfg: OcrConfiguration) => {
    try {
      await ocrConfigAdminApi.activate(cfg.id);
      toast.notifySuccess(
        `Đã kích hoạt cấu hình "${cfg.name}" cho toàn bộ hệ thống OCR.`,
      );
      await loadConfigs();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError
          ? err.message
          : 'Không thể kích hoạt cấu hình này.',
      );
    }
  };

  const handleDelete = async (cfg: OcrConfiguration) => {
    if (cfg.isActive) {
      toast.notifyError(
        'Không thể xóa cấu hình đang áp dụng. Hãy kích hoạt cấu hình khác trước.',
      );
      return;
    }
    if (!window.confirm(`Xóa cấu hình OCR "${cfg.name}"?`)) return;
    try {
      await ocrConfigAdminApi.delete(cfg.id);
      toast.notifySuccess(`Đã xóa cấu hình "${cfg.name}".`);
      await loadConfigs();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể xóa cấu hình OCR.',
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
            Cấu hình Quét OCR & Ngưỡng AI
          </h1>
          <p style={{ margin: 0, fontSize: 13.5, color: 'var(--text-muted)' }}>
            Quản lý model Gemini Vision, API Key và các ngưỡng kiểm duyệt độ tin
            cậy, dung lượng ảnh, số mục tách tối đa cho tính năng quét sổ tiêm.
          </p>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          <button
            type="button"
            className="btn btn-outline"
            onClick={loadConfigs}
            disabled={loading}
          >
            <RefreshCw size={15} /> Tải lại
          </button>
          <button type="button" className="btn btn-primary" onClick={openCreate}>
            <Plus size={16} /> Thêm cấu hình OCR
          </button>
        </div>
      </div>

      {/* Active OCR Profile Summary Banner */}
      {activeConfig && (
        <div
          className="card card-pad"
          style={{
            marginBottom: 22,
            background: 'linear-gradient(135deg, #f0fdfa 0%, #ffffff 100%)',
            borderColor: 'rgba(13, 148, 136, 0.35)',
          }}
        >
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              flexWrap: 'wrap',
              gap: 12,
              marginBottom: 14,
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
              <div
                className="kpi-icon"
                style={{ background: 'var(--primary)', color: '#ffffff' }}
              >
                <ScanLine size={20} />
              </div>
              <div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                  <span style={{ fontWeight: 700, fontSize: 16 }}>
                    {activeConfig.name}
                  </span>
                  <span className="badge badge-active">
                    <CheckCircle2 size={13} /> Đang áp dụng
                  </span>
                </div>
                <div style={{ fontSize: 13, color: 'var(--text-secondary)' }}>
                  Model: <code className="mono">{activeConfig.model}</code> •{' '}
                  API Key:{' '}
                  {activeConfig.hasApiKey ? (
                    <span style={{ color: 'var(--safe)', fontWeight: 600 }}>
                      Đã cấu hình ({activeConfig.apiKeyMasked})
                    </span>
                  ) : (
                    <span style={{ color: 'var(--warning)', fontWeight: 600 }}>
                      Chưa nhập trong DB (dùng fallback appsettings)
                    </span>
                  )}
                </div>
              </div>
            </div>
            <button
              type="button"
              className="btn btn-outline"
              onClick={() => openEdit(activeConfig)}
            >
              <Sliders size={14} /> Điều chỉnh ngưỡng
            </button>
          </div>

          <div className="kpi-grid">
            <div
              style={{
                padding: '10px 14px',
                borderRadius: 10,
                background: '#ffffff',
                border: '1px solid var(--border)',
              }}
            >
              <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
                Ngưỡng tin cậy tối thiểu
              </div>
              <div style={{ fontSize: 20, fontWeight: 700, color: 'var(--primary)' }}>
                {Math.round(activeConfig.confidenceThreshold * 100)}%
              </div>
            </div>
            <div
              style={{
                padding: '10px 14px',
                borderRadius: 10,
                background: '#ffffff',
                border: '1px solid var(--border)',
              }}
            >
              <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
                Ngưỡng cảnh báo thấp
              </div>
              <div style={{ fontSize: 20, fontWeight: 700, color: 'var(--warning)' }}>
                {Math.round(activeConfig.lowConfidenceThreshold * 100)}%
              </div>
            </div>
            <div
              style={{
                padding: '10px 14px',
                borderRadius: 10,
                background: '#ffffff',
                border: '1px solid var(--border)',
              }}
            >
              <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
                Ảnh tối đa / Số mục tối đa
              </div>
              <div style={{ fontSize: 20, fontWeight: 700 }}>
                {activeConfig.maxImageSizeMb} MB / {activeConfig.maxItemsPerScan} mục
              </div>
            </div>
            <div
              style={{
                padding: '10px 14px',
                borderRadius: 10,
                background: '#ffffff',
                border: '1px solid var(--border)',
              }}
            >
              <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
                Temperature / Timeout
              </div>
              <div style={{ fontSize: 20, fontWeight: 700 }}>
                {activeConfig.temperature} / {activeConfig.timeoutSeconds}s
              </div>
            </div>
          </div>
        </div>
      )}

      {/* Configurations Table */}
      <div className="card">
        <div
          className="card-pad"
          style={{
            borderBottom: '1px solid var(--border)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
          }}
        >
          <h3 style={{ margin: 0, fontSize: 16 }}>
            Danh sách cấu hình OCR ({configs.length})
          </h3>
        </div>

        {configs.length === 0 ? (
          <div className="empty-box">
            <img src="/images/petcare_vet_clinic.jpg" alt="OCR Config" />
            <div style={{ fontWeight: 600, color: 'var(--text-secondary)' }}>
              {loading
                ? 'Đang tải danh sách cấu hình OCR...'
                : 'Chưa có cấu hình OCR nào trong hệ thống'}
            </div>
            <div style={{ marginTop: 12 }}>
              <button
                type="button"
                className="btn btn-primary"
                onClick={openCreate}
              >
                <Plus size={15} /> Tạo cấu hình OCR đầu tiên
              </button>
            </div>
          </div>
        ) : (
          <div className="table-wrap">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Tên cấu hình</th>
                  <th>Model & API Key</th>
                  <th>Ngưỡng tin cậy / Cảnh báo</th>
                  <th>Giới hạn ảnh & mục</th>
                  <th>Trạng thái</th>
                  <th style={{ textAlign: 'right' }}>Thao tác</th>
                </tr>
              </thead>
              <tbody>
                {configs.map((cfg) => (
                  <tr key={cfg.id}>
                    <td>
                      <div style={{ fontWeight: 600 }}>{cfg.name}</div>
                      {cfg.customPromptNotes && (
                        <div
                          style={{
                            fontSize: 12,
                            color: 'var(--text-muted)',
                            maxWidth: 260,
                            overflow: 'hidden',
                            textOverflow: 'ellipsis',
                            whiteSpace: 'nowrap',
                          }}
                        >
                          {cfg.customPromptNotes}
                        </div>
                      )}
                    </td>
                    <td>
                      <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                        <Cpu size={14} color="var(--primary)" />
                        <code className="mono" style={{ fontSize: 12.5 }}>
                          {cfg.model}
                        </code>
                      </div>
                      <div
                        style={{
                          fontSize: 12,
                          color: cfg.hasApiKey ? 'var(--safe)' : 'var(--text-muted)',
                          marginTop: 2,
                        }}
                      >
                        <KeyRound size={11} style={{ marginRight: 4 }} />
                        {cfg.hasApiKey
                          ? cfg.apiKeyMasked
                          : 'Dùng key appsettings'}
                      </div>
                    </td>
                    <td className="mono" style={{ fontSize: 13 }}>
                      ≥ {Math.round(cfg.confidenceThreshold * 100)}% • Cảnh báo &lt;{' '}
                      {Math.round(cfg.lowConfidenceThreshold * 100)}%
                      <div style={{ fontSize: 11.5, color: 'var(--text-muted)' }}>
                        Temp: {cfg.temperature} • Timeout: {cfg.timeoutSeconds}s
                      </div>
                    </td>
                    <td className="mono" style={{ fontSize: 13 }}>
                      ≤ {cfg.maxImageSizeMb} MB • ≤ {cfg.maxItemsPerScan} mục
                    </td>
                    <td>
                      {cfg.isActive ? (
                        <span className="badge badge-active">Đang áp dụng</span>
                      ) : (
                        <span className="badge badge-inactive">Dự phòng</span>
                      )}
                    </td>
                    <td style={{ textAlign: 'right' }}>
                      <div
                        style={{
                          display: 'inline-flex',
                          gap: 6,
                          justifyContent: 'flex-end',
                        }}
                      >
                        {!cfg.isActive && (
                          <button
                            type="button"
                            className="btn btn-outline"
                            style={{ padding: '5px 10px', fontSize: 12 }}
                            onClick={() => handleActivate(cfg)}
                          >
                            Kích hoạt
                          </button>
                        )}
                        <button
                          type="button"
                          className="btn-icon"
                          title="Chỉnh sửa cấu hình"
                          onClick={() => openEdit(cfg)}
                        >
                          <Edit3 size={15} />
                        </button>
                        <button
                          type="button"
                          className="btn-icon"
                          style={{
                            color: cfg.isActive
                              ? 'var(--text-muted)'
                              : 'var(--danger)',
                          }}
                          disabled={cfg.isActive}
                          title={
                            cfg.isActive
                              ? 'Không thể xóa cấu hình đang kích hoạt'
                              : 'Xóa cấu hình'
                          }
                          onClick={() => handleDelete(cfg)}
                        >
                          <Trash2 size={15} />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {/* Create / Edit OCR Configuration Modal */}
      {modalOpen && (
        <div className="modal-backdrop">
          <div className="modal-card" style={{ maxWidth: 580 }}>
            <div className="modal-header">
              <h3 style={{ margin: 0, fontSize: 18 }}>
                {editing
                  ? `Chỉnh sửa cấu hình "${editing.name}"`
                  : 'Thêm cấu hình Quét OCR mới'}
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
                  gridTemplateColumns: '1.3fr 1fr',
                  gap: 12,
                }}
              >
                <div className="field">
                  <label>Tên cấu hình</label>
                  <input
                    type="text"
                    className="input"
                    placeholder="Ví dụ: Gemini 2.5 Flash Chính xác cao"
                    value={form.name}
                    onChange={(e) => setForm({ ...form, name: e.target.value })}
                    required
                  />
                </div>
                <div className="field">
                  <label>Model Gemini</label>
                  <input
                    type="text"
                    list="gemini-model-presets"
                    className="input mono"
                    value={form.model}
                    onChange={(e) => setForm({ ...form, model: e.target.value })}
                    required
                  />
                  <datalist id="gemini-model-presets">
                    {PRESET_MODELS.map((m) => (
                      <option key={m} value={m} />
                    ))}
                  </datalist>
                </div>
              </div>

              <div className="field">
                <label>
                  Gemini API Key{' '}
                  {editing?.hasApiKey
                    ? `(Đang lưu: ${editing.apiKeyMasked} — để trống nếu giữ nguyên)`
                    : '(không bắt buộc nếu đã cấu hình trong appsettings)'}
                </label>
                <input
                  type="password"
                  className="input mono"
                  placeholder="AIzaSy..."
                  value={form.apiKey || ''}
                  onChange={(e) =>
                    setForm({
                      ...form,
                      apiKey: e.target.value,
                      clearApiKey: false,
                    })
                  }
                />
                {editing?.hasApiKey && (
                  <label
                    style={{
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: 6,
                      fontWeight: 500,
                      fontSize: 12.5,
                      marginTop: 4,
                      cursor: 'pointer',
                    }}
                  >
                    <input
                      type="checkbox"
                      checked={Boolean(form.clearApiKey)}
                      onChange={(e) =>
                        setForm({ ...form, clearApiKey: e.target.checked })
                      }
                    />
                    Xóa API Key đang lưu trong DB (quay về dùng appsettings)
                  </label>
                )}
              </div>

              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: '1fr 1fr',
                  gap: 14,
                }}
              >
                <div className="field">
                  <label>
                    Ngưỡng tin cậy tối thiểu:{' '}
                    <strong style={{ color: 'var(--primary)' }}>
                      {Math.round(form.confidenceThreshold * 100)}%
                    </strong>
                  </label>
                  <input
                    type="range"
                    min={0.1}
                    max={1.0}
                    step={0.05}
                    value={form.confidenceThreshold}
                    onChange={(e) =>
                      setForm({
                        ...form,
                        confidenceThreshold: Number(e.target.value),
                      })
                    }
                  />
                </div>
                <div className="field">
                  <label>
                    Ngưỡng cảnh báo thấp:{' '}
                    <strong style={{ color: 'var(--warning)' }}>
                      {Math.round(form.lowConfidenceThreshold * 100)}%
                    </strong>
                  </label>
                  <input
                    type="range"
                    min={0.05}
                    max={0.95}
                    step={0.05}
                    value={form.lowConfidenceThreshold}
                    onChange={(e) =>
                      setForm({
                        ...form,
                        lowConfidenceThreshold: Number(e.target.value),
                      })
                    }
                  />
                </div>
              </div>

              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: 'repeat(4, 1fr)',
                  gap: 10,
                }}
              >
                <div className="field">
                  <label>Temperature</label>
                  <input
                    type="number"
                    className="input mono"
                    min={0}
                    max={1}
                    step={0.05}
                    value={form.temperature}
                    onChange={(e) =>
                      setForm({ ...form, temperature: Number(e.target.value) })
                    }
                  />
                </div>
                <div className="field">
                  <label>Ảnh tối đa (MB)</label>
                  <input
                    type="number"
                    className="input mono"
                    min={1}
                    max={20}
                    value={form.maxImageSizeMb}
                    onChange={(e) =>
                      setForm({
                        ...form,
                        maxImageSizeMb: Number(e.target.value),
                      })
                    }
                  />
                </div>
                <div className="field">
                  <label>Mục tối đa/lần</label>
                  <input
                    type="number"
                    className="input mono"
                    min={1}
                    max={50}
                    value={form.maxItemsPerScan}
                    onChange={(e) =>
                      setForm({
                        ...form,
                        maxItemsPerScan: Number(e.target.value),
                      })
                    }
                  />
                </div>
                <div className="field">
                  <label>Timeout (giây)</label>
                  <input
                    type="number"
                    className="input mono"
                    min={10}
                    max={120}
                    value={form.timeoutSeconds}
                    onChange={(e) =>
                      setForm({
                        ...form,
                        timeoutSeconds: Number(e.target.value),
                      })
                    }
                  />
                </div>
              </div>

              <div className="field">
                <label>Ghi chú / Quy tắc Prompt bổ sung (không bắt buộc)</label>
                <textarea
                  className="input"
                  rows={3}
                  placeholder="Ví dụ: Ưu tiên đọc đúng tên vắc-xin 5 bệnh/7 bệnh và số lô trên tem dán..."
                  value={form.customPromptNotes || ''}
                  onChange={(e) =>
                    setForm({ ...form, customPromptNotes: e.target.value })
                  }
                />
              </div>

              <label
                style={{
                  display: 'inline-flex',
                  alignItems: 'center',
                  gap: 8,
                  fontSize: 13.5,
                  fontWeight: 600,
                  cursor: 'pointer',
                }}
              >
                <input
                  type="checkbox"
                  checked={form.isActive}
                  onChange={(e) =>
                    setForm({ ...form, isActive: e.target.checked })
                  }
                />
                Kích hoạt áp dụng ngay cấu hình này cho hệ thống quét OCR
              </label>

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
                  {saving ? 'Đang lưu...' : 'Lưu cấu hình OCR'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
