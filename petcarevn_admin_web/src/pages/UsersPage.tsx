import { useCallback, useEffect, useState, type FormEvent } from 'react';
import {
  AlertTriangle,
  ChevronLeft,
  ChevronRight,
  Lock,
  RefreshCw,
  Search,
  Shield,
  Unlock,
} from 'lucide-react';
import { usersAdminApi } from '../api/adminService';
import { ApiError } from '../api/client';
import { useToast } from '../components/ToastProvider';
import { useAdminAuth } from '../context/AuthContext';
import type { PagedResponse, UserProfile } from '../types/api';

export function UsersPage() {
  const auth = useAdminAuth();
  const toast = useToast();

  const [paged, setPaged] = useState<PagedResponse<UserProfile>>({
    items: [],
    page: 1,
    pageSize: 20,
    totalCount: 0,
    totalPages: 1,
    hasPreviousPage: false,
    hasNextPage: false,
  });
  const [keyword, setKeyword] = useState('');
  const [roleFilter, setRoleFilter] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [page, setPage] = useState(1);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadUsers = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const isActiveParam =
        statusFilter === 'ACTIVE'
          ? true
          : statusFilter === 'LOCKED'
            ? false
            : undefined;
      const res = await usersAdminApi.listUsers({
        keyword: keyword.trim() || undefined,
        role: roleFilter || undefined,
        isActive: isActiveParam,
        page,
        pageSize: 20,
      });
      setPaged(res);
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : 'Không thể tải danh sách người dùng từ máy chủ.',
      );
    } finally {
      setLoading(false);
    }
  }, [keyword, roleFilter, statusFilter, page]);

  useEffect(() => {
    loadUsers();
  }, [loadUsers]);

  const handleSearchSubmit = (e: FormEvent) => {
    e.preventDefault();
    setPage(1);
    loadUsers();
  };

  const handleToggleActive = async (user: UserProfile) => {
    if (user.id === auth.adminUser?.id) {
      toast.notifyError('Không thể tự khóa tài khoản Admin đang đăng nhập.');
      return;
    }
    const nextActive = !user.isActive;
    try {
      await usersAdminApi.updateUserStatus(user.id, nextActive);
      toast.notifySuccess(
        nextActive
          ? `Đã mở khóa tài khoản ${user.email}.`
          : `Đã khóa tài khoản ${user.email}.`,
      );
      await loadUsers();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError
          ? err.message
          : 'Không thể cập nhật trạng thái tài khoản.',
      );
    }
  };

  const handleToggleRole = async (user: UserProfile) => {
    if (user.id === auth.adminUser?.id) {
      toast.notifyError('Không thể tự hạ quyền tài khoản Admin hiện tại.');
      return;
    }
    const nextRole = user.role.toLowerCase() === 'admin' ? 'User' : 'Admin';
    if (
      !window.confirm(
        `Đổi vai trò tài khoản "${user.email}" sang "${nextRole}"?`,
      )
    ) {
      return;
    }
    try {
      await usersAdminApi.updateUserRole(user.id, nextRole);
      toast.notifySuccess(`Đã cập nhật quyền ${nextRole} cho ${user.email}.`);
      await loadUsers();
    } catch (err) {
      toast.notifyError(
        err instanceof ApiError
          ? err.message
          : 'Không thể cập nhật vai trò người dùng.',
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
            Quản lý Tài khoản Người dùng
          </h1>
          <p style={{ margin: 0, fontSize: 13.5, color: 'var(--text-muted)' }}>
            Tra cứu tài khoản chủ nuôi & quản trị viên, khóa/mở khóa hoặc phân
            quyền hệ thống.
          </p>
        </div>
        <button
          type="button"
          className="btn btn-outline"
          onClick={loadUsers}
          disabled={loading}
        >
          <RefreshCw size={15} /> Tải lại
        </button>
      </div>

      {error && (
        <div className="alert alert-warning">
          <AlertTriangle size={18} style={{ flexShrink: 0 }} />
          <span>{error}</span>
        </div>
      )}

      <div className="card">
        <form
          onSubmit={handleSearchSubmit}
          className="card-pad"
          style={{
            borderBottom: '1px solid var(--border)',
            display: 'flex',
            alignItems: 'center',
            gap: 12,
            flexWrap: 'wrap',
          }}
        >
          <div style={{ position: 'relative', flex: 1, minWidth: 240 }}>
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
              style={{ paddingLeft: 34 }}
              placeholder="Tìm theo họ tên, email hoặc số điện thoại..."
              value={keyword}
              onChange={(e) => setKeyword(e.target.value)}
            />
          </div>

          <select
            className="select"
            style={{ width: 150 }}
            value={roleFilter}
            onChange={(e) => {
              setRoleFilter(e.target.value);
              setPage(1);
            }}
          >
            <option value="">Tất cả vai trò</option>
            <option value="Admin">Admin</option>
            <option value="User">User</option>
          </select>

          <select
            className="select"
            style={{ width: 165 }}
            value={statusFilter}
            onChange={(e) => {
              setStatusFilter(e.target.value);
              setPage(1);
            }}
          >
            <option value="">Tất cả trạng thái</option>
            <option value="ACTIVE">Đang hoạt động</option>
            <option value="LOCKED">Đã khóa</option>
          </select>

          <button type="submit" className="btn btn-primary">
            Lọc kết quả
          </button>
        </form>

        {paged.items.length === 0 ? (
          <div className="empty-box">
            <img src="/images/petcare_logo.png" alt="Users" />
            <div style={{ fontWeight: 600, color: 'var(--text-secondary)' }}>
              {loading
                ? 'Đang tải danh sách người dùng...'
                : 'Chưa có dữ liệu người dùng để hiển thị'}
            </div>
            <div style={{ fontSize: 13, marginTop: 4 }}>
              Khi Backend kết nối và có endpoint quản lý Users, danh sách sẽ
              hiển thị trực tiếp tại đây.
            </div>
          </div>
        ) : (
          <>
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Họ và tên</th>
                    <th>Email</th>
                    <th>Số điện thoại</th>
                    <th>Vai trò</th>
                    <th>Trạng thái</th>
                    <th>Ngày tạo</th>
                    <th style={{ textAlign: 'right' }}>Thao tác</th>
                  </tr>
                </thead>
                <tbody>
                  {paged.items.map((u) => {
                    const isAdmin = u.role.toLowerCase() === 'admin';
                    return (
                      <tr key={u.id}>
                        <td style={{ fontWeight: 600 }}>{u.fullName}</td>
                        <td className="mono" style={{ fontSize: 13 }}>
                          {u.email}
                        </td>
                        <td>{u.phoneNumber || '—'}</td>
                        <td>
                          <span
                            className={`badge ${
                              isAdmin ? 'badge-admin' : 'badge-inactive'
                            }`}
                          >
                            {u.role}
                          </span>
                        </td>
                        <td>
                          <span
                            className={`badge ${
                              u.isActive ? 'badge-active' : 'badge-inactive'
                            }`}
                          >
                            {u.isActive ? 'Hoạt động' : 'Đã khóa'}
                          </span>
                        </td>
                        <td className="mono" style={{ fontSize: 12.5 }}>
                          {u.createdAt
                            ? new Date(u.createdAt).toLocaleDateString('vi-VN')
                            : '—'}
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
                              title="Đổi vai trò User / Admin"
                              onClick={() => handleToggleRole(u)}
                            >
                              <Shield size={15} />
                            </button>
                            <button
                              type="button"
                              className="btn-icon"
                              title={
                                u.isActive
                                  ? 'Khóa tài khoản'
                                  : 'Mở khóa tài khoản'
                              }
                              onClick={() => handleToggleActive(u)}
                            >
                              {u.isActive ? (
                                <Lock size={15} />
                              ) : (
                                <Unlock size={15} />
                              )}
                            </button>
                          </div>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>

            <div
              className="card-pad"
              style={{
                borderTop: '1px solid var(--border)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                fontSize: 13,
                color: 'var(--text-muted)',
              }}
            >
              <span>
                Tổng cộng <strong>{paged.totalCount}</strong> tài khoản • Trang{' '}
                {paged.page}/{paged.totalPages}
              </span>
              <div style={{ display: 'flex', gap: 8 }}>
                <button
                  type="button"
                  className="btn btn-outline"
                  disabled={!paged.hasPreviousPage}
                  onClick={() => setPage((p) => Math.max(1, p - 1))}
                >
                  <ChevronLeft size={15} /> Trước
                </button>
                <button
                  type="button"
                  className="btn btn-outline"
                  disabled={!paged.hasNextPage}
                  onClick={() => setPage((p) => p + 1)}
                >
                  Sau <ChevronRight size={15} />
                </button>
              </div>
            </div>
          </>
        )}
      </div>
    </div>
  );
}
