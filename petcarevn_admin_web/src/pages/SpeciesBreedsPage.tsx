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
  PetBreed,
  PetSpecies,
  UpsertPetBreedPayload,
  UpsertPetSpeciesPayload,
} from '../types/api';

export function SpeciesBreedsPage() {
  const toast = useToast();

  const [speciesList, setSpeciesList] = useState<PetSpecies[]>([]);
  const [selectedSpeciesId, setSelectedSpeciesId] = useState<string>('');
  const [breedsList, setBreedsList] = useState<PetBreed[]>([]);

  const [loadingSpecies, setLoadingSpecies] = useState(true);
  const [loadingBreeds, setLoadingBreeds] = useState(false);

  const [speciesSearch, setSpeciesSearch] = useState('');
  const [speciesStatusFilter, setSpeciesStatusFilter] = useState('ALL');
  const [breedSearch, setBreedSearch] = useState('');
  const [breedStatusFilter, setBreedStatusFilter] = useState('ALL');

  // Species Modal State
  const [speciesModalOpen, setSpeciesModalOpen] = useState(false);
  const [editingSpecies, setEditingSpecies] = useState<PetSpecies | null>(null);
  const [spForm, setSpForm] = useState<UpsertPetSpeciesPayload>({
    code: '',
    name: '',
    iconUrl: '',
    displayOrder: 1,
    status: 'Active',
  });
  const [savingSpecies, setSavingSpecies] = useState(false);

  // Breed Modal State
  const [breedModalOpen, setBreedModalOpen] = useState(false);
  const [editingBreed, setEditingBreed] = useState<PetBreed | null>(null);
  const [brForm, setBrForm] = useState<UpsertPetBreedPayload>({
    speciesId: '',
    name: '',
    displayOrder: 1,
    status: 'Active',
  });
  const [savingBreed, setSavingBreed] = useState(false);

  const loadSpecies = useCallback(async () => {
    setLoadingSpecies(true);
    try {
      const data = await catalogAdminApi.listSpecies({ includeBreeds: true });
      const sorted = [...data].sort(
        (a, b) => a.displayOrder - b.displayOrder || a.name.localeCompare(b.name),
      );
      setSpeciesList(sorted);

      if (sorted.length > 0) {
        const nextSelected =
          sorted.find((s) => s.id === selectedSpeciesId)?.id || sorted[0].id;
        setSelectedSpeciesId(nextSelected);
        const target = sorted.find((s) => s.id === nextSelected);
        if (target?.breeds && target.breeds.length > 0) {
          setBreedsList(target.breeds);
        } else {
          const fetchedBreeds = await catalogAdminApi
            .listBreedsBySpecies(nextSelected)
            .catch(() => []);
          setBreedsList(fetchedBreeds);
        }
      } else {
        setSelectedSpeciesId('');
        setBreedsList([]);
      }
    } catch (err) {
      toast.notifyError(
        err instanceof Error
          ? err.message
          : 'Không tải được danh mục Loài từ máy chủ.',
      );
    } finally {
      setLoadingSpecies(false);
    }
  }, [selectedSpeciesId, toast]);

  useEffect(() => {
    loadSpecies();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const handleSelectSpecies = async (sp: PetSpecies) => {
    setSelectedSpeciesId(sp.id);
    if (sp.breeds && sp.breeds.length > 0) {
      setBreedsList(sp.breeds);
    }
    setLoadingBreeds(true);
    try {
      const freshBreeds = await catalogAdminApi.listBreedsBySpecies(sp.id);
      setBreedsList(freshBreeds);
    } catch {
      // Keep embedded breeds from species payload if dedicated endpoint isn't separate
    } finally {
      setLoadingBreeds(false);
    }
  };

  const selectedSpecies = useMemo(
    () => speciesList.find((s) => s.id === selectedSpeciesId) || null,
    [speciesList, selectedSpeciesId],
  );

  const filteredSpecies = useMemo(() => {
    return speciesList.filter((sp) => {
      const matchSearch =
        !speciesSearch.trim() ||
        sp.name.toLowerCase().includes(speciesSearch.toLowerCase()) ||
        sp.code.toLowerCase().includes(speciesSearch.toLowerCase());
      const matchStatus =
        speciesStatusFilter === 'ALL' ||
        sp.status.toLowerCase() === speciesStatusFilter.toLowerCase();
      return matchSearch && matchStatus;
    });
  }, [speciesList, speciesSearch, speciesStatusFilter]);

  const filteredBreeds = useMemo(() => {
    return [...breedsList]
      .sort(
        (a, b) => a.displayOrder - b.displayOrder || a.name.localeCompare(b.name),
      )
      .filter((b) => {
        const matchSearch =
          !breedSearch.trim() ||
          b.name.toLowerCase().includes(breedSearch.toLowerCase());
        const matchStatus =
          breedStatusFilter === 'ALL' ||
          b.status.toLowerCase() === breedStatusFilter.toLowerCase();
        return matchSearch && matchStatus;
      });
  }, [breedsList, breedSearch, breedStatusFilter]);

  // --- Species Handlers ---

  const openCreateSpecies = () => {
    setEditingSpecies(null);
    setSpForm({
      code: '',
      name: '',
      iconUrl: '',
      displayOrder: speciesList.length + 1,
      status: 'Active',
    });
    setSpeciesModalOpen(true);
  };

  const openEditSpecies = (sp: PetSpecies) => {
    setEditingSpecies(sp);
    setSpForm({
      code: sp.code,
      name: sp.name,
      iconUrl: sp.iconUrl || '',
      displayOrder: sp.displayOrder,
      status: sp.status,
    });
    setSpeciesModalOpen(true);
  };

  const handleSaveSpecies = async (e: FormEvent) => {
    e.preventDefault();
    setSavingSpecies(true);
    try {
      const payload: UpsertPetSpeciesPayload = {
        code: spForm.code.trim().toUpperCase(),
        name: spForm.name.trim(),
        iconUrl: spForm.iconUrl?.trim() ? spForm.iconUrl.trim() : null,
        displayOrder: Number(spForm.displayOrder) || 0,
        status: spForm.status || 'Active',
      };
      if (editingSpecies) {
        await catalogAdminApi.updateSpecies(editingSpecies.id, payload);
        toast.notifySuccess(`Đã cập nhật loài "${payload.name}".`);
      } else {
        await catalogAdminApi.createSpecies(payload);
        toast.notifySuccess(`Đã thêm loài mới "${payload.name}".`);
      }
      setSpeciesModalOpen(false);
      await loadSpecies();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể lưu thông tin Loài.',
      );
    } finally {
      setSavingSpecies(false);
    }
  };

  const handleToggleSpeciesStatus = async (sp: PetSpecies) => {
    const nextStatus =
      sp.status.toLowerCase() === 'active' ? 'Inactive' : 'Active';
    try {
      await catalogAdminApi.updateSpeciesStatus(sp.id, nextStatus);
      toast.notifySuccess(
        `Đã chuyển loài "${sp.name}" sang trạng thái ${nextStatus}.`,
      );
      await loadSpecies();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError
          ? err.message
          : 'Không thể đổi trạng thái Loài.',
      );
    }
  };

  const handleDeleteSpecies = async (sp: PetSpecies) => {
    if (
      !window.confirm(
        `Bạn có chắc chắn muốn xóa loài "${sp.name}" (${sp.code})?`,
      )
    ) {
      return;
    }
    try {
      await catalogAdminApi.deleteSpecies(sp.id);
      toast.notifySuccess(`Đã xóa loài "${sp.name}".`);
      await loadSpecies();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể xóa Loài này.',
      );
    }
  };

  // --- Breeds Handlers ---

  const openCreateBreed = () => {
    if (!selectedSpecies) return;
    setEditingBreed(null);
    setBrForm({
      speciesId: selectedSpecies.id,
      name: '',
      displayOrder: breedsList.length + 1,
      status: 'Active',
    });
    setBreedModalOpen(true);
  };

  const openEditBreed = (breed: PetBreed) => {
    setEditingBreed(breed);
    setBrForm({
      speciesId: breed.speciesId || selectedSpeciesId,
      name: breed.name,
      displayOrder: breed.displayOrder,
      status: breed.status,
    });
    setBreedModalOpen(true);
  };

  const handleSaveBreed = async (e: FormEvent) => {
    e.preventDefault();
    setSavingBreed(true);
    try {
      const payload: UpsertPetBreedPayload = {
        speciesId: brForm.speciesId,
        name: brForm.name.trim(),
        displayOrder: Number(brForm.displayOrder) || 0,
        status: brForm.status || 'Active',
      };
      if (editingBreed) {
        await catalogAdminApi.updateBreed(editingBreed.id, payload);
        toast.notifySuccess(`Đã cập nhật giống "${payload.name}".`);
      } else {
        await catalogAdminApi.createBreed(payload);
        toast.notifySuccess(`Đã thêm giống "${payload.name}".`);
      }
      setBreedModalOpen(false);
      await loadSpecies();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể lưu thông tin Giống.',
      );
    } finally {
      setSavingBreed(false);
    }
  };

  const handleToggleBreedStatus = async (breed: PetBreed) => {
    const nextStatus =
      breed.status.toLowerCase() === 'active' ? 'Inactive' : 'Active';
    try {
      await catalogAdminApi.updateBreedStatus(
        breed.id,
        breed.speciesId || selectedSpeciesId,
        nextStatus,
      );
      toast.notifySuccess(
        `Đã chuyển giống "${breed.name}" sang trạng thái ${nextStatus}.`,
      );
      await loadSpecies();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError
          ? err.message
          : 'Không thể đổi trạng thái Giống.',
      );
    }
  };

  const handleDeleteBreed = async (breed: PetBreed) => {
    if (
      !window.confirm(`Bạn có chắc chắn muốn xóa giống "${breed.name}" không?`)
    ) {
      return;
    }
    try {
      await catalogAdminApi.deleteBreed(
        breed.id,
        breed.speciesId || selectedSpeciesId,
      );
      toast.notifySuccess(`Đã xóa giống "${breed.name}".`);
      await loadSpecies();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError ? err.message : 'Không thể xóa Giống này.',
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
            Quản lý Loài & Giống thú cưng (1 Loài → N Giống)
          </h1>
          <p style={{ margin: 0, fontSize: 13.5, color: 'var(--text-muted)' }}>
            Thêm, sửa, đổi trạng thái Active/Inactive hoặc xóa{' '}
            <code className="mono">PetSpecies</code> và{' '}
            <code className="mono">PetBreeds</code> thay vì hardcode enum.
          </p>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          <button
            type="button"
            className="btn btn-outline"
            onClick={loadSpecies}
            disabled={loadingSpecies}
          >
            <RefreshCw size={15} /> Tải lại
          </button>
          <button
            type="button"
            className="btn btn-primary"
            onClick={openCreateSpecies}
          >
            <Plus size={16} /> Thêm Loài mới
          </button>
        </div>
      </div>

      <div className="split-catalog">
        {/* LEFT PANEL: PetSpecies */}
        <div className="card card-pad">
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              marginBottom: 12,
            }}
          >
            <h3 style={{ margin: 0, fontSize: 16 }}>
              Danh sách Loài ({filteredSpecies.length})
            </h3>
            <select
              className="select"
              style={{ width: 120, padding: '6px 8px', fontSize: 12.5 }}
              value={speciesStatusFilter}
              onChange={(e) => setSpeciesStatusFilter(e.target.value)}
            >
              <option value="ALL">Tất cả</option>
              <option value="Active">Active</option>
              <option value="Inactive">Inactive</option>
            </select>
          </div>

          <div style={{ position: 'relative', marginBottom: 14 }}>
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
              placeholder="Tìm tên loài hoặc mã (DOG, CAT...)"
              value={speciesSearch}
              onChange={(e) => setSpeciesSearch(e.target.value)}
            />
          </div>

          {filteredSpecies.length === 0 ? (
            <div className="empty-box" style={{ padding: '24px 12px' }}>
              <img src="/images/petcare_home_care.jpg" alt="Empty Species" />
              <div style={{ fontSize: 13.5 }}>
                {loadingSpecies
                  ? 'Đang tải danh mục Loài...'
                  : 'Chưa có Loài nào phù hợp.'}
              </div>
            </div>
          ) : (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 9 }}>
              {filteredSpecies.map((sp) => {
                const isSelected = sp.id === selectedSpeciesId;
                const isActive = sp.status.toLowerCase() === 'active';
                return (
                  <div
                    key={sp.id}
                    className={`species-item ${isSelected ? 'selected' : ''}`}
                    onClick={() => handleSelectSpecies(sp)}
                  >
                    <div style={{ minWidth: 0 }}>
                      <div
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: 7,
                          flexWrap: 'wrap',
                        }}
                      >
                        <span style={{ fontWeight: 700, fontSize: 14.5 }}>
                          {sp.name}
                        </span>
                        <span
                          className="mono"
                          style={{
                            fontSize: 11.5,
                            background: 'var(--bg-subtle)',
                            padding: '1px 6px',
                            borderRadius: 4,
                            border: '1px solid var(--border)',
                          }}
                        >
                          {sp.code}
                        </span>
                        <span
                          className={`badge ${
                            isActive ? 'badge-active' : 'badge-inactive'
                          }`}
                        >
                          {sp.status}
                        </span>
                      </div>
                      <div
                        style={{
                          fontSize: 12,
                          color: 'var(--text-muted)',
                          marginTop: 4,
                        }}
                      >
                        {sp.breeds?.length || 0} giống • Thứ tự #{sp.displayOrder}
                      </div>
                    </div>

                    <div
                      style={{ display: 'flex', gap: 5, flexShrink: 0 }}
                      onClick={(e) => e.stopPropagation()}
                    >
                      <button
                        type="button"
                        className="btn-icon"
                        title="Sửa loài"
                        onClick={() => openEditSpecies(sp)}
                      >
                        <Edit3 size={14} />
                      </button>
                      <button
                        type="button"
                        className="btn-icon"
                        title={isActive ? 'Ngưng kích hoạt' : 'Kích hoạt lại'}
                        onClick={() => handleToggleSpeciesStatus(sp)}
                      >
                        <Power size={14} />
                      </button>
                      <button
                        type="button"
                        className="btn-icon"
                        style={{ color: 'var(--danger)' }}
                        title="Xóa loài"
                        onClick={() => handleDeleteSpecies(sp)}
                      >
                        <Trash2 size={14} />
                      </button>
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </div>

        {/* RIGHT PANEL: PetBreeds of Selected Species */}
        <div className="card">
          <div
            className="card-pad"
            style={{
              borderBottom: '1px solid var(--border)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              flexWrap: 'wrap',
              gap: 12,
            }}
          >
            <div>
              <h3 style={{ margin: '0 0 3px', fontSize: 17 }}>
                {selectedSpecies
                  ? `Danh sách Giống thuộc loài "${selectedSpecies.name}" (${selectedSpecies.code})`
                  : 'Danh sách Giống thú cưng'}
              </h3>
              <div style={{ fontSize: 13, color: 'var(--text-muted)' }}>
                {selectedSpecies
                  ? `Tổng cộng ${filteredBreeds.length} giống hiển thị`
                  : 'Hãy chọn một Loài ở cột bên trái để xem và thêm Giống'}
              </div>
            </div>

            <div style={{ display: 'flex', gap: 10, alignItems: 'center' }}>
              <div style={{ position: 'relative' }}>
                <Search
                  size={14}
                  style={{
                    position: 'absolute',
                    left: 10,
                    top: 10,
                    color: 'var(--text-muted)',
                  }}
                />
                <input
                  type="text"
                  className="input"
                  style={{
                    paddingLeft: 30,
                    width: 200,
                    fontSize: 13,
                    paddingTop: 7,
                    paddingBottom: 7,
                  }}
                  placeholder="Tìm tên giống..."
                  value={breedSearch}
                  onChange={(e) => setBreedSearch(e.target.value)}
                />
              </div>
              <select
                className="select"
                style={{ width: 120, padding: '7px 8px', fontSize: 13 }}
                value={breedStatusFilter}
                onChange={(e) => setBreedStatusFilter(e.target.value)}
              >
                <option value="ALL">Tất cả</option>
                <option value="Active">Active</option>
                <option value="Inactive">Inactive</option>
              </select>
              <button
                type="button"
                className="btn btn-primary"
                disabled={!selectedSpecies}
                onClick={openCreateBreed}
              >
                <Plus size={15} /> Thêm Giống
              </button>
            </div>
          </div>

          {!selectedSpecies || filteredBreeds.length === 0 ? (
            <div className="empty-box">
              <img src="/images/petcare_grooming_care.jpg" alt="PetBreeds" />
              <div style={{ fontWeight: 600, color: 'var(--text-secondary)' }}>
                {loadingBreeds
                  ? 'Đang tải danh sách Giống...'
                  : selectedSpecies
                    ? `Chưa có Giống nào trong loài "${selectedSpecies.name}"`
                    : 'Chưa có Loài nào được chọn'}
              </div>
              {selectedSpecies && (
                <div style={{ marginTop: 12 }}>
                  <button
                    type="button"
                    className="btn btn-primary"
                    onClick={openCreateBreed}
                  >
                    <Plus size={15} /> Thêm Giống đầu tiên cho{' '}
                    {selectedSpecies.name}
                  </button>
                </div>
              )}
            </div>
          ) : (
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Thứ tự</th>
                    <th>Tên Giống thú cưng</th>
                    <th>Thuộc Loài</th>
                    <th>Trạng thái</th>
                    <th style={{ textAlign: 'right' }}>Thao tác</th>
                  </tr>
                </thead>
                <tbody>
                  {filteredBreeds.map((b) => {
                    const isActive = b.status.toLowerCase() === 'active';
                    return (
                      <tr key={b.id}>
                        <td className="mono" style={{ width: 85 }}>
                          #{b.displayOrder}
                        </td>
                        <td style={{ fontWeight: 600 }}>{b.name}</td>
                        <td>
                          <span className="badge badge-admin">
                            {selectedSpecies.name}
                          </span>
                        </td>
                        <td>
                          <span
                            className={`badge ${
                              isActive ? 'badge-active' : 'badge-inactive'
                            }`}
                          >
                            {b.status}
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
                              title="Chỉnh sửa giống"
                              onClick={() => openEditBreed(b)}
                            >
                              <Edit3 size={15} />
                            </button>
                            <button
                              type="button"
                              className="btn-icon"
                              title={
                                isActive
                                  ? 'Đổi sang Inactive'
                                  : 'Đổi sang Active'
                              }
                              onClick={() => handleToggleBreedStatus(b)}
                            >
                              <Power size={15} />
                            </button>
                            <button
                              type="button"
                              className="btn-icon"
                              style={{ color: 'var(--danger)' }}
                              title="Xóa giống"
                              onClick={() => handleDeleteBreed(b)}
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
      </div>

      {/* Create / Edit PetSpecies Modal */}
      {speciesModalOpen && (
        <div className="modal-backdrop">
          <div className="modal-card">
            <div className="modal-header">
              <h3 style={{ margin: 0, fontSize: 18 }}>
                {editingSpecies
                  ? `Chỉnh sửa Loài "${editingSpecies.name}"`
                  : 'Thêm Loài thú cưng mới'}
              </h3>
              <button
                type="button"
                className="btn-icon"
                onClick={() => setSpeciesModalOpen(false)}
              >
                <X size={16} />
              </button>
            </div>

            <form onSubmit={handleSaveSpecies}>
              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: '1fr 1.4fr',
                  gap: 12,
                }}
              >
                <div className="field">
                  <label>Mã Loài (Code)</label>
                  <input
                    type="text"
                    className="input mono"
                    placeholder="DOG, CAT, RABBIT..."
                    value={spForm.code}
                    onChange={(e) =>
                      setSpForm({ ...spForm, code: e.target.value.toUpperCase() })
                    }
                    required
                  />
                </div>
                <div className="field">
                  <label>Tên hiển thị</label>
                  <input
                    type="text"
                    className="input"
                    placeholder="Chó, Mèo, Thỏ, Hamster..."
                    value={spForm.name}
                    onChange={(e) =>
                      setSpForm({ ...spForm, name: e.target.value })
                    }
                    required
                  />
                </div>
              </div>

              <div className="field">
                <label>Icon URL (không bắt buộc)</label>
                <input
                  type="text"
                  className="input"
                  placeholder="https://... hoặc /uploads/icons/dog.svg"
                  value={spForm.iconUrl || ''}
                  onChange={(e) =>
                    setSpForm({ ...spForm, iconUrl: e.target.value })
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
                    value={spForm.displayOrder}
                    onChange={(e) =>
                      setSpForm({
                        ...spForm,
                        displayOrder: Number(e.target.value),
                      })
                    }
                  />
                </div>
                <div className="field">
                  <label>Trạng thái</label>
                  <select
                    className="select"
                    value={spForm.status}
                    onChange={(e) =>
                      setSpForm({ ...spForm, status: e.target.value })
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
                  onClick={() => setSpeciesModalOpen(false)}
                >
                  Hủy
                </button>
                <button
                  type="submit"
                  className="btn btn-primary"
                  disabled={savingSpecies}
                >
                  {savingSpecies ? 'Đang lưu...' : 'Lưu thông tin Loài'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Create / Edit PetBreed Modal */}
      {breedModalOpen && (
        <div className="modal-backdrop">
          <div className="modal-card">
            <div className="modal-header">
              <h3 style={{ margin: 0, fontSize: 18 }}>
                {editingBreed
                  ? `Chỉnh sửa Giống "${editingBreed.name}"`
                  : 'Thêm Giống thú cưng mới'}
              </h3>
              <button
                type="button"
                className="btn-icon"
                onClick={() => setBreedModalOpen(false)}
              >
                <X size={16} />
              </button>
            </div>

            <form onSubmit={handleSaveBreed}>
              <div className="field">
                <label>Thuộc Loài (PetSpecies)</label>
                <select
                  className="select"
                  value={brForm.speciesId}
                  onChange={(e) =>
                    setBrForm({ ...brForm, speciesId: e.target.value })
                  }
                  required
                >
                  {speciesList.map((sp) => (
                    <option key={sp.id} value={sp.id}>
                      {sp.name} ({sp.code})
                    </option>
                  ))}
                </select>
              </div>

              <div className="field">
                <label>Tên Giống thú cưng</label>
                <input
                  type="text"
                  className="input"
                  placeholder="Ví dụ: Pembroke Welsh Corgi, Poodle Toy, Mèo Anh lông ngắn..."
                  value={brForm.name}
                  onChange={(e) =>
                    setBrForm({ ...brForm, name: e.target.value })
                  }
                  required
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
                    value={brForm.displayOrder}
                    onChange={(e) =>
                      setBrForm({
                        ...brForm,
                        displayOrder: Number(e.target.value),
                      })
                    }
                  />
                </div>
                <div className="field">
                  <label>Trạng thái</label>
                  <select
                    className="select"
                    value={brForm.status}
                    onChange={(e) =>
                      setBrForm({ ...brForm, status: e.target.value })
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
                  onClick={() => setBreedModalOpen(false)}
                >
                  Hủy
                </button>
                <button
                  type="submit"
                  className="btn btn-primary"
                  disabled={savingBreed}
                >
                  {savingBreed ? 'Đang lưu...' : 'Lưu thông tin Giống'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
