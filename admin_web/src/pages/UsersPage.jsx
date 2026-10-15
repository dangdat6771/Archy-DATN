import React, { useEffect, useState } from 'react';
import {
  UserPlus,
  Search,
  KeyRound,
  Ban,
  CheckCircle,
  Copy,
  Check,
  AlertCircle,
  ShieldAlert,
} from 'lucide-react';
import { api } from '../core/api/client';
import Modal from '../components/Modal';

export default function UsersPage() {
  const [users, setUsers] = useState([]);
  const [pagination, setPagination] = useState({ page: 1, limit: 10, total: 0, totalPages: 1 });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  // Filters
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('');

  // Create Student Modal State
  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [newEmail, setNewEmail] = useState('');
  const [newName, setNewName] = useState('');
  const [createSubmitting, setCreateSubmitting] = useState(false);
  const [createError, setCreateError] = useState(null);

  // Password Display Modal State (after create or reset)
  const [createdResult, setCreatedResult] = useState(null);
  const [copied, setCopied] = useState(false);

  // Status Confirm Modal State
  const [statusTarget, setStatusTarget] = useState(null); // { user, nextStatus }
  const [statusSubmitting, setStatusSubmitting] = useState(false);

  // Reset Password Confirm Modal State
  const [resetTarget, setResetTarget] = useState(null);
  const [resetSubmitting, setResetSubmitting] = useState(false);

  async function fetchUsers(page = 1) {
    try {
      setLoading(true);
      setError(null);
      let query = `/admin/users?page=${page}&limit=10`;
      if (search.trim()) query += `&q=${encodeURIComponent(search.trim())}`;
      if (statusFilter) query += `&status=${statusFilter}`;

      const res = await api.get(query);
      setUsers(res.data.items);
      setPagination(res.data.pagination);
    } catch (err) {
      setError(err.message || 'Không thể tải danh sách tài khoản');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchUsers(1);
  }, [statusFilter]);

  function handleSearchSubmit(e) {
    e.preventDefault();
    fetchUsers(1);
  }

  async function handleCreateStudent(e) {
    e.preventDefault();
    setCreateError(null);
    setCreateSubmitting(true);

    try {
      const res = await api.post('/admin/users', {
        email: newEmail,
        displayName: newName,
      });

      setIsCreateOpen(false);
      setNewEmail('');
      setNewName('');
      setCreatedResult({
        email: res.data.user.email,
        displayName: res.data.user.displayName,
        temporaryPassword: res.data.temporaryPassword,
      });
      fetchUsers(1);
    } catch (err) {
      setCreateError(err.message || 'Không thể tạo tài khoản');
    } finally {
      setCreateSubmitting(false);
    }
  }

  async function handleConfirmStatusChange() {
    if (!statusTarget) return;
    setStatusSubmitting(true);

    try {
      await api.patch(`/admin/users/${statusTarget.user.id}`, {
        status: statusTarget.nextStatus,
      });
      setStatusTarget(null);
      fetchUsers(pagination.page);
    } catch (err) {
      alert(err.message || 'Không thể cập nhật trạng thái');
    } finally {
      setStatusSubmitting(false);
    }
  }

  async function handleConfirmResetPassword() {
    if (!resetTarget) return;
    setResetSubmitting(true);

    try {
      const res = await api.post(`/admin/users/${resetTarget.id}/reset-password`);
      setResetTarget(null);
      setCreatedResult({
        email: resetTarget.email,
        displayName: resetTarget.displayName,
        temporaryPassword: res.data.temporaryPassword,
      });
      fetchUsers(pagination.page);
    } catch (err) {
      alert(err.message || 'Không thể reset mật khẩu');
    } finally {
      setResetSubmitting(false);
    }
  }

  function handleCopyPassword(password) {
    navigator.clipboard.writeText(password);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  }

  return (
    <div>
      <div className="page-header">
        <div>
          <h1 className="page-title">Quản lý Tài khoản</h1>
          <p className="page-subtitle">Quản trị danh sách sinh viên, cấp tài khoản và bảo mật quyền truy cập</p>
        </div>
        <button className="btn btn-primary" onClick={() => setIsCreateOpen(true)}>
          <UserPlus size={18} />
          <span>Cấp tài khoản Sinh viên</span>
        </button>
      </div>

      {error && (
        <div className="alert alert-error">
          <AlertCircle size={18} />
          <span>{error}</span>
        </div>
      )}

      {/* Filter and Search Bar */}
      <div className="card" style={{ marginBottom: '20px' }}>
        <div style={{ padding: '16px 20px', display: 'flex', gap: '16px', alignItems: 'center', flexWrap: 'wrap' }}>
          <form onSubmit={handleSearchSubmit} style={{ display: 'flex', gap: '8px', flex: 1, minWidth: '280px' }}>
            <div style={{ position: 'relative', width: '100%' }}>
              <input
                type="text"
                className="form-input"
                placeholder="Tìm theo tên hoặc email..."
                value={search}
                onChange={(e) => setSearch(e.target.value)}
              />
            </div>
            <button type="submit" className="btn btn-secondary">
              <Search size={16} />
              <span>Tìm</span>
            </button>
          </form>

          <div style={{ width: '180px' }}>
            <select
              className="form-select"
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
            >
              <option value="">Tất cả trạng thái</option>
              <option value="active">Đang hoạt động</option>
              <option value="disabled">Bị khóa</option>
            </select>
          </div>
        </div>
      </div>

      {/* Users Table */}
      <div className="card">
        <div className="table-wrapper">
          <table className="data-table">
            <thead>
              <tr>
                <th>Họ và tên</th>
                <th>Email</th>
                <th>Vai trò</th>
                <th>Trạng thái</th>
                <th>Mật khẩu</th>
                <th>Ngày tạo</th>
                <th style={{ textAlign: 'right' }}>Thao tác</th>
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan="7" style={{ textAlign: 'center', padding: '32px', color: 'var(--text-muted)' }}>
                    Đang tải danh sách tài khoản...
                  </td>
                </tr>
              ) : users.length === 0 ? (
                <tr>
                  <td colSpan="7" style={{ textAlign: 'center', padding: '32px', color: 'var(--text-muted)' }}>
                    Không tìm thấy tài khoản nào phù hợp.
                  </td>
                </tr>
              ) : (
                users.map((u) => (
                  <tr key={u.id}>
                    <td style={{ fontWeight: 600 }}>{u.displayName}</td>
                    <td>{u.email}</td>
                    <td>
                      <span className={`badge ${u.role === 'admin' ? 'badge-primary' : 'badge-neutral'}`}>
                        {u.role === 'admin' ? 'Quản trị viên' : 'Sinh viên'}
                      </span>
                    </td>
                    <td>
                      <span className={`badge ${u.status === 'active' ? 'badge-success' : 'badge-danger'}`}>
                        {u.status === 'active' ? 'Hoạt động' : 'Bị khóa'}
                      </span>
                    </td>
                    <td>
                      {u.mustChangePassword ? (
                        <span className="badge badge-warning">Cần đổi</span>
                      ) : (
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.8125rem' }}>Đã thiết lập</span>
                      )}
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: '0.8125rem' }}>
                      {new Date(u.createdAt).toLocaleDateString('vi-VN')}
                    </td>
                    <td style={{ textAlign: 'right' }}>
                      <div style={{ display: 'inline-flex', gap: '6px' }}>
                        {u.role !== 'admin' && (
                          <>
                            <button
                              className="btn btn-secondary btn-sm"
                              title="Reset mật khẩu"
                              onClick={() => setResetTarget(u)}
                            >
                              <KeyRound size={14} />
                              <span>Reset</span>
                            </button>

                            {u.status === 'active' ? (
                              <button
                                className="btn btn-outline-danger btn-sm"
                                title="Khóa tài khoản"
                                onClick={() => setStatusTarget({ user: u, nextStatus: 'disabled' })}
                              >
                                <Ban size={14} />
                                <span>Khóa</span>
                              </button>
                            ) : (
                              <button
                                className="btn btn-secondary btn-sm"
                                style={{ color: '#059669' }}
                                title="Kích hoạt lại"
                                onClick={() => setStatusTarget({ user: u, nextStatus: 'active' })}
                              >
                                <CheckCircle size={14} />
                                <span>Mở khóa</span>
                              </button>
                            )}
                          </>
                        )}
                      </div>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>

        {/* Pagination */}
        {pagination.totalPages > 1 && (
          <div style={{ padding: '16px 20px', display: 'flex', justifyContent: 'space-between', alignItems: 'center', borderTop: '1px solid var(--border)' }}>
            <span style={{ fontSize: '0.875rem', color: 'var(--text-muted)' }}>
              Trang {pagination.page} / {pagination.totalPages} (Tổng: {pagination.total} tài khoản)
            </span>
            <div style={{ display: 'flex', gap: '8px' }}>
              <button
                className="btn btn-secondary btn-sm"
                disabled={pagination.page <= 1}
                onClick={() => fetchUsers(pagination.page - 1)}
              >
                Trang trước
              </button>
              <button
                className="btn btn-secondary btn-sm"
                disabled={pagination.page >= pagination.totalPages}
                onClick={() => fetchUsers(pagination.page + 1)}
              >
                Trang sau
              </button>
            </div>
          </div>
        )}
      </div>

      {/* Modal: Tạo sinh viên */}
      <Modal
        isOpen={isCreateOpen}
        onClose={() => !createSubmitting && setIsCreateOpen(false)}
        title="Cấp tài khoản Sinh viên mới"
      >
        {createError && (
          <div className="alert alert-error">
            <span>{createError}</span>
          </div>
        )}
        <form onSubmit={handleCreateStudent}>
          <div className="form-group">
            <label className="form-label" htmlFor="studentEmail">Email sinh viên</label>
            <input
              id="studentEmail"
              type="email"
              className="form-input"
              required
              placeholder="kientruc_k65@archy.edu.vn"
              value={newEmail}
              onChange={(e) => setNewEmail(e.target.value)}
            />
          </div>

          <div className="form-group">
            <label className="form-label" htmlFor="studentName">Họ và tên sinh viên</label>
            <input
              id="studentName"
              type="text"
              className="form-input"
              required
              placeholder="Nguyễn Văn An"
              value={newName}
              onChange={(e) => setNewName(e.target.value)}
            />
          </div>

          <p style={{ fontSize: '0.8125rem', color: 'var(--text-muted)', marginBottom: '18px' }}>
            Hệ thống sẽ tự động tạo mật khẩu tạm thời ngẫu nhiên. Sinh viên bắt buộc phải đổi mật khẩu ở lần đăng nhập đầu tiên.
          </p>

          <div className="modal-footer" style={{ margin: '0 -24px -24px -24px' }}>
            <button
              type="button"
              className="btn btn-secondary"
              onClick={() => setIsCreateOpen(false)}
              disabled={createSubmitting}
            >
              Hủy
            </button>
            <button type="submit" className="btn btn-primary" disabled={createSubmitting}>
              {createSubmitting ? 'Đang tạo...' : 'Xác nhận cấp tài khoản'}
            </button>
          </div>
        </form>
      </Modal>

      {/* Modal: Hiển thị mật khẩu tạm sau khi tạo hoặc reset */}
      <Modal
        isOpen={Boolean(createdResult)}
        onClose={() => setCreatedResult(null)}
        title="Cấp mật khẩu tạm thành công"
      >
        {createdResult && (
          <div>
            <div className="alert alert-success" style={{ marginBottom: '16px' }}>
              <CheckCircle size={18} />
              <span>Tài khoản đã sẵn sàng. Hãy gửi thông tin đăng nhập bên dưới cho sinh viên:</span>
            </div>

            <div style={{ backgroundColor: 'var(--bg-subtle)', padding: '16px', borderRadius: '8px', marginBottom: '16px' }}>
              <div style={{ fontSize: '0.875rem', marginBottom: '6px' }}>
                <strong>Tên sinh viên:</strong> {createdResult.displayName}
              </div>
              <div style={{ fontSize: '0.875rem', marginBottom: '12px' }}>
                <strong>Email đăng nhập:</strong> {createdResult.email}
              </div>

              <div style={{ fontSize: '0.875rem', fontWeight: 600, marginBottom: '6px' }}>
                Mật khẩu tạm thời:
              </div>
              <div style={{ display: 'flex', gap: '8px', alignItems: 'center' }}>
                <code style={{ fontSize: '1.125rem', letterSpacing: '1px', padding: '8px 12px', background: '#ffffff', border: '1px solid var(--border)', flex: 1 }}>
                  {createdResult.temporaryPassword}
                </code>
                <button
                  type="button"
                  className="btn btn-primary btn-sm"
                  onClick={() => handleCopyPassword(createdResult.temporaryPassword)}
                >
                  {copied ? <Check size={16} /> : <Copy size={16} />}
                  <span>{copied ? 'Đã sao chép' : 'Sao chép'}</span>
                </button>
              </div>
            </div>

            <div style={{ display: 'flex', alignItems: 'center', gap: '8px', color: '#b45309', fontSize: '0.8125rem' }}>
              <ShieldAlert size={16} />
              <span>Lưu ý: Mật khẩu này chỉ xuất hiện MỘT LẦN duy nhất tại đây.</span>
            </div>

            <div className="modal-footer" style={{ margin: '20px -24px -24px -24px' }}>
              <button
                type="button"
                className="btn btn-primary"
                onClick={() => setCreatedResult(null)}
              >
                Đã lưu thông tin
              </button>
            </div>
          </div>
        )}
      </Modal>

      {/* Modal: Xác nhận khóa tài khoản */}
      <Modal
        isOpen={Boolean(statusTarget)}
        onClose={() => !statusSubmitting && setStatusTarget(null)}
        title={statusTarget?.nextStatus === 'disabled' ? 'Xác nhận khóa tài khoản' : 'Xác nhận mở khóa tài khoản'}
      >
        {statusTarget && (
          <div>
            <p style={{ fontSize: '0.925rem', marginBottom: '16px' }}>
              {statusTarget.nextStatus === 'disabled' ? (
                <>
                  Bạn có chắc chắn muốn khóa tài khoản của sinh viên <strong>{statusTarget.user.displayName}</strong> ({statusTarget.user.email})?
                  Sau khi khóa, mọi phiên đăng nhập của sinh viên này sẽ bị thu hồi ngay lập tức.
                </>
              ) : (
                <>
                  Bạn có chắc chắn muốn kích hoạt lại tài khoản cho sinh viên <strong>{statusTarget.user.displayName}</strong>?
                </>
              )}
            </p>

            <div className="modal-footer" style={{ margin: '0 -24px -24px -24px' }}>
              <button
                type="button"
                className="btn btn-secondary"
                onClick={() => setStatusTarget(null)}
                disabled={statusSubmitting}
              >
                Hủy
              </button>
              <button
                type="button"
                className={`btn ${statusTarget.nextStatus === 'disabled' ? 'btn-danger' : 'btn-primary'}`}
                onClick={handleConfirmStatusChange}
                disabled={statusSubmitting}
              >
                {statusSubmitting ? 'Đang xử lý...' : statusTarget.nextStatus === 'disabled' ? 'Xác nhận khóa' : 'Xác nhận mở khóa'}
              </button>
            </div>
          </div>
        )}
      </Modal>

      {/* Modal: Xác nhận Reset mật khẩu */}
      <Modal
        isOpen={Boolean(resetTarget)}
        onClose={() => !resetSubmitting && setResetTarget(null)}
        title="Xác nhận Reset mật khẩu"
      >
        {resetTarget && (
          <div>
            <p style={{ fontSize: '0.925rem', marginBottom: '16px' }}>
              Hệ thống sẽ sinh một mật khẩu tạm mới cho tài khoản <strong>{resetTarget.displayName}</strong> ({resetTarget.email}) và thu hồi mọi phiên đăng nhập hiện tại.
            </p>

            <div className="modal-footer" style={{ margin: '0 -24px -24px -24px' }}>
              <button
                type="button"
                className="btn btn-secondary"
                onClick={() => setResetTarget(null)}
                disabled={resetSubmitting}
              >
                Hủy
              </button>
              <button
                type="button"
                className="btn btn-primary"
                onClick={handleConfirmResetPassword}
                disabled={resetSubmitting}
              >
                {resetSubmitting ? 'Đang xử lý...' : 'Xác nhận Reset'}
              </button>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
