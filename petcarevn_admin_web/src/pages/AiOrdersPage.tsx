import { useCallback, useEffect, useState } from 'react';
import { CheckCircle2, Receipt, XCircle } from 'lucide-react';
import { aiPackagesAdminApi } from '../api/adminService';
import { ApiError } from '../api/client';
import { useToast } from '../components/ToastProvider';
import type { AiPackageOrder } from '../types/api';

const formatVnd = (n: number) => `${n.toLocaleString('vi-VN')} đ`;

export function AiOrdersPage() {
  const toast = useToast();
  const [orders, setOrders] = useState<AiPackageOrder[]>([]);
  const [statusFilter, setStatusFilter] = useState('');
  const [loading, setLoading] = useState(true);

  const loadOrders = useCallback(async () => {
    setLoading(true);
    try {
      setOrders(await aiPackagesAdminApi.listOrders(statusFilter || undefined));
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Không thể tải danh sách đơn hàng.');
    } finally {
      setLoading(false);
    }
  }, [statusFilter, toast]);

  useEffect(() => {
    loadOrders();
  }, [loadOrders]);

  async function handleApprove(order: AiPackageOrder) {
    if (!window.confirm(`Xác nhận đã nhận ${formatVnd(order.amountVnd)} cho đơn ${order.orderCode} và cộng lượt ngay?`)) return;
    try {
      await aiPackagesAdminApi.approveOrder(order.id);
      toast.notifySuccess(`Đã duyệt đơn ${order.orderCode} và cộng lượt cho ${order.userEmail}.`);
      await loadOrders();
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Duyệt đơn thất bại.');
    }
  }

  async function handleCancel(order: AiPackageOrder) {
    if (!window.confirm(`Hủy đơn hàng ${order.orderCode}?`)) return;
    try {
      await aiPackagesAdminApi.cancelOrder(order.id);
      toast.notifySuccess(`Đã hủy đơn ${order.orderCode}.`);
      await loadOrders();
    } catch (err) {
      toast.notifyError(err instanceof ApiError ? err.message : 'Hủy đơn thất bại.');
    }
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
      <div className="page-header">
        <div>
          <h1 className="page-title" style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
            <Receipt size={24} style={{ color: '#0d9488' }} />
            Đơn mua gói lượt AI
          </h1>
          <p className="page-subtitle">
            Duyệt đơn đã thanh toán để hệ thống tự động cộng lượt lẻ hoặc kích hoạt gói PetCare Plus (idempotent).
          </p>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          <select className="input" value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
            <option value="">Tất cả trạng thái</option>
            <option value="PENDING">Chờ duyệt</option>
            <option value="PAID">Đã thanh toán</option>
            <option value="CANCELLED">Đã hủy</option>
          </select>
        </div>
      </div>

      <div className="card" style={{ padding: 18 }}>
        <div className="table-wrap">
          <table className="data-table">
            <thead>
              <tr>
                <th>Mã đơn</th>
                <th>Người mua</th>
                <th>Gói</th>
                <th>Số tiền</th>
                <th>Trạng thái</th>
                <th>Ngày tạo</th>
                <th style={{ textAlign: 'right' }}>Thao tác</th>
              </tr>
            </thead>
            <tbody>
              {orders.map((o) => (
                <tr key={o.id}>
                  <td className="mono" style={{ fontWeight: 600 }}>{o.orderCode}</td>
                  <td>{o.userEmail}</td>
                  <td>{o.packageName}</td>
                  <td style={{ fontWeight: 600 }}>{formatVnd(o.amountVnd)}</td>
                  <td>
                    <span className={`badge ${o.status === 'PAID' ? 'badge-active' : o.status === 'PENDING' ? 'badge-admin' : 'badge-inactive'}`}>
                      {o.status}
                    </span>
                  </td>
                  <td>{new Date(o.createdAt).toLocaleString('vi-VN')}</td>
                  <td>
                    {o.status === 'PENDING' && (
                      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 6 }}>
                        <button type="button" className="btn btn-primary btn-sm" onClick={() => handleApprove(o)}>
                          <CheckCircle2 size={14} /> Duyệt & Cộng lượt
                        </button>
                        <button type="button" className="btn btn-danger btn-sm" onClick={() => handleCancel(o)}>
                          <XCircle size={14} />
                        </button>
                      </div>
                    )}
                  </td>
                </tr>
              ))}
              {!loading && orders.length === 0 && (
                <tr>
                  <td colSpan={7} style={{ textAlign: 'center', padding: 32, color: '#64748b' }}>
                    Chưa có đơn hàng nào.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
