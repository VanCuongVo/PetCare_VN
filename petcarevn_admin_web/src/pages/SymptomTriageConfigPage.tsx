import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { HeartPulse, Save } from 'lucide-react';
import { symptomTriageConfigAdminApi } from '../api/adminService';
import { ApiError } from '../api/client';
import { useToast } from '../components/ToastProvider';
import type { SymptomTriageConfig } from '../types/api';

export function SymptomTriageConfigPage() {
  const toast = useToast();
  const [config, setConfig] = useState<SymptomTriageConfig | null>(null);
  const [saving, setSaving] = useState(false);

  const [name, setName] = useState('');
  const [model, setModel] = useState('gemini-3.5-flash-lite');
  const [apiKey, setApiKey] = useState('');
  const [monthlyFreeQuota, setMonthlyFreeQuota] = useState(5);
  const [maxImageSizeMb, setMaxImageSizeMb] = useState(5);
  const [timeoutSeconds, setTimeoutSeconds] = useState(60);
  const [temperature, setTemperature] = useState(0.2);
  const [customPromptNotes, setCustomPromptNotes] = useState('');

  const loadConfig = useCallback(async () => {
    try {
      const list = await symptomTriageConfigAdminApi.list();
      const first = list[0] ?? null;
      setConfig(first);
      if (first) {
        setName(first.name);
        setModel(first.model);
        setMonthlyFreeQuota(first.monthlyFreeQuota);
        setMaxImageSizeMb(first.maxImageSizeMb);
        setTimeoutSeconds(first.timeoutSeconds);
        setTemperature(first.temperature);
        setCustomPromptNotes(first.customPromptNotes ?? '');
      }
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Không thể tải cấu hình AI Sàng lọc.');
    }
  }, [toast]);

  useEffect(() => {
    loadConfig();
  }, [loadConfig]);

  async function handleSave(e: FormEvent) {
    e.preventDefault();
    if (!config) return;
    setSaving(true);
    try {
      const updated = await symptomTriageConfigAdminApi.update(config.id, {
        name: name.trim(),
        model: model.trim(),
        apiKey: apiKey.trim() || null,
        monthlyFreeQuota: Number(monthlyFreeQuota) || 5,
        maxImageSizeMb: Number(maxImageSizeMb) || 5,
        timeoutSeconds: Number(timeoutSeconds) || 60,
        temperature: Number(temperature),
        customPromptNotes: customPromptNotes.trim() || null,
        isActive: true,
      });
      setConfig(updated);
      setApiKey('');
      toast.notifySuccess('Đã lưu cấu hình AI sàng lọc triệu chứng.');
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Lưu thất bại.');
    } finally {
      setSaving(false);
    }
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 20, maxWidth: 760 }}>
      <div className="page-header">
        <div>
          <h1 className="page-title" style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <HeartPulse size={24} style={{ color: '#0d9488' }} />
            Cấu hình sàng lọc triệu chứng
          </h1>
          <p className="page-subtitle">
            Kiểm soát chi phí bằng giới hạn số lượt miễn phí mỗi tháng (dùng chung Quét sổ tiêm OCR & Sàng lọc triệu chứng).
          </p>
        </div>
      </div>

      {config && (
        <form className="card" onSubmit={handleSave} style={{ padding: 22, display: 'flex', flexDirection: 'column', gap: 16 }}>
          <div className="field">
            <label className="label">Tên cấu hình</label>
            <input className="input" value={name} onChange={(e) => setName(e.target.value)} required />
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 14 }}>
            <div className="field">
              <label className="label">Model Gemini</label>
              <input className="input mono" value={model} onChange={(e) => setModel(e.target.value)} required />
            </div>
            <div className="field">
              <label className="label">Lượt miễn phí / tháng / tài khoản</label>
              <input
                type="number"
                min={1}
                max={100}
                className="input"
                value={monthlyFreeQuota}
                onChange={(e) => setMonthlyFreeQuota(Number(e.target.value))}
                required
              />
            </div>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 14 }}>
            <div className="field">
              <label className="label">Ảnh tối đa (MB)</label>
              <input type="number" min={1} max={20} className="input" value={maxImageSizeMb} onChange={(e) => setMaxImageSizeMb(Number(e.target.value))} />
            </div>
            <div className="field">
              <label className="label">Timeout (giây)</label>
              <input type="number" min={10} max={120} className="input" value={timeoutSeconds} onChange={(e) => setTimeoutSeconds(Number(e.target.value))} />
            </div>
            <div className="field">
              <label className="label">Temperature</label>
              <input type="number" step="0.05" min={0} max={1} className="input" value={temperature} onChange={(e) => setTemperature(Number(e.target.value))} />
            </div>
          </div>

          <div className="field">
            <label className="label">API Key riêng (để trống sẽ tự dùng key đang bật của OCR)</label>
            <input
              type="password"
              className="input mono"
              placeholder={config.hasCustomApiKey ? '•••••••• (Đã có key riêng)' : 'Đang dùng chung key với Cấu hình Quét OCR'}
              value={apiKey}
              onChange={(e) => setApiKey(e.target.value)}
            />
          </div>

          <div className="field">
            <label className="label">Ghi chú hướng dẫn bổ sung cho AI</label>
            <textarea className="input" rows={3} value={customPromptNotes} onChange={(e) => setCustomPromptNotes(e.target.value)} />
          </div>

          <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
            <button type="submit" className="btn btn-primary" disabled={saving}>
              <Save size={16} /> {saving ? 'Đang lưu...' : 'Lưu cấu hình'}
            </button>
          </div>
        </form>
      )}
    </div>
  );
}
