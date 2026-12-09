import React, { useEffect, useState } from 'react';
import {
  Users,
  UserPlus,
  Search,
  KeyRound,
  Ban,
  CheckCircle2,
  Copy,
  Check,
  AlertCircle,
  ShieldAlert,
  ShieldCheck,
  RefreshCw,
  Mail,
  UserCheck,
  Lock,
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
  const [roleFilter, setRoleFilter] = useState('');

  // Create Account Modal State
  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [newEmail, setNewEmail] = useState('');
  const [newName, setNewName] = useState('');
  const [newRole, setNewRole] = useState('student');
  const [createSubmitting, setCreateSubmitting] = useState(false);
  const [createError, setCreateError] = useState(null);

  // Password Display Modal State (after create or reset)
  const [createdResult, setCreatedResult] = useState(null);
  const [copied, setCopied] = useState(false);

  // Status Confirm Modal State
  const [statusTarget, setStatusTarget] = useState(null);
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
      if (roleFilter) query += `&role=${roleFilter}`;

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
  }, [statusFilter, roleFilter]);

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
        email: newEmail.trim(),
        displayName: newName.trim(),
        role: newRole,
      });

      setIsCreateOpen(false);
      setNewEmail('');
      setNewName('');
      setNewRole('student');
      setCreatedResult({
        email: res.data.user.email,
        displayName: res.data.user.displayName,
        role: res.data.user.role,
        temporaryPassword: res.data.temporaryPassword,
        type: 'create',
      });
      fetchUsers(1);
    } catch (err) {
      setCreateError(err.message || 'Lỗi khi tạo tài khoản sinh viên');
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
      alert(err.message || 'Không thể cập nhật trạng thái tài khoản');
    } finally {
      setStatusSubmitting(false);
    }
  }

  async function handleConfirmResetPassword() {
    if (!resetTarget) return;
    setResetSubmitting(true);

    try {
      const res = await api.post(`/admin/users/${resetTarget.id}/reset-password`);
      const user = resetTarget;
      setResetTarget(null);
      setCreatedResult({
        email: user.email,
        displayName: user.displayName,
        temporaryPassword: res.data.temporaryPassword,
        type: 'reset',
      });
    } catch (err) {
      alert(err.message || 'Không thể đặt lại mật khẩu');
    } finally {
      setResetSubmitting(false);
    }
  }

  function handleCopyPassword() {
    if (!createdResult?.temporaryPassword) return;
    navigator.clipboard.writeText(createdResult.temporaryPassword);
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  }

  const stats = {
    total: pagination.total || users.length,
    active: users.filter((u) => u.status === 'active').length,
    disabled: users.filter((u) => u.status === 'disabled').length,
  };

  return (
    <div>
      {/* Header trang */}
      <div className="page-header">
        <div>
          <h1 className="page-title">
            <Users size={28} color="var(--primary)" />
            <span>Quản lý Tài khoản Hệ thống</span>
          </h1>
          <p className="page-subtitle">
            Cấp tài khoản Sinh viên hoặc Khoa Ngoại ngữ kèm mật khẩu tạm thời, khóa tài khoản hoặc khôi phục mật khẩu.
          </p>
        </div>
        <button onClick={() => setIsCreateOpen(true)} className="btn btn-primary">
          <UserPlus size={18} />
          <span>Cấp tài khoản mới</span>
        </button>
      </div>

      {error && (
        <div className="alert alert-error">
          <AlertCircle size={18} />
          <span>{error}</span>
        </div>
      )}

      {/* Thẻ thống kê */}
      <div className="stats-grid">
        <div className="stat-card">
          <div className="stat-icon">
            <Users size={26} />
          </div>
          <div>
            <div className="stat-label">Tổng số tài khoản</div>
            <div className="stat-value">{stats.total}</div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon emerald">
            <UserCheck size={26} />
          </div>
          <div>
            <div className="stat-label">Đang hoạt động</div>
            <div className="stat-value">{stats.active}</div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon" style={{ background: 'var(--danger-light)', color: 'var(--danger)' }}>
            <Ban size={26} />
          </div>
          <div>
            <div className="stat-label">Đã bị khóa</div>
            <div className="stat-value">{stats.disabled}</div>
          </div>
        </div>
      </div>

      {/* Thanh tìm kiếm & bộ lọc */}
      <div className="card" style={{ marginBottom: '24px', padding: '16px 20px' }}>
        <form onSubmit={handleSearchSubmit} className="filter-bar" style={{ margin: 0 }}>
          <div className="filter-group">
            <div className="search-input-wrapper">
              <Search size={18} />
              <input
                type="text"
                placeholder="Tìm theo email hoặc họ tên..."
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                className="form-control"
              />
            </div>

            <select
              value={roleFilter}
              onChange={(e) => setRoleFilter(e.target.value)}
              className="form-control"
              style={{ width: '185px' }}
            >
              <option value="">Tất cả vai trò</option>
              <option value="student">Sinh viên</option>
              <option value="lecturer">Khoa Ngoại ngữ</option>
              <option value="admin">Quản trị viên</option>
            </select>

            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="form-control"
              style={{ width: '180px' }}
            >
              <option value="">Tất cả trạng thái</option>
              <option value="active">Đang hoạt động</option>
              <option value="disabled">Đã khóa</option>
            </select>

            <button type="submit" className="btn btn-secondary btn-sm">
              Tìm kiếm
            </button>
          </div>

          <button
            type="button"
            onClick={() => fetchUsers(pagination.page)}
            className="btn btn-secondary btn-sm"
            disabled={loading}
          >
            <RefreshCw size={15} className={loading ? 'spin' : ''} />
            <span>Làm mới</span>
          </button>
        </form>
      </div>

      {/* Bảng danh sách tài khoản */}
      <div className="card table-container">
        {loading && users.length === 0 ? (
          <div style={{ padding: '60px', textAlign: 'center', color: 'var(--text-muted)' }}>
            <RefreshCw size={28} className="spin" style={{ display: 'inline-block', marginBottom: '12px', color: 'var(--primary)' }} />
            <p style={{ fontWeight: 600 }}>Đang tải danh sách tài khoản...</p>
          </div>
        ) : users.length === 0 ? (
          <div style={{ padding: '60px', textAlign: 'center' }}>
            <Users size={48} style={{ marginBottom: '16px', color: 'var(--text-dim)', opacity: 0.6 }} />
            <h3 style={{ fontSize: '1.15rem', fontWeight: 700, color: 'var(--text-main)', marginBottom: '6px' }}>
              Không tìm thấy tài khoản nào
            </h3>
            <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem' }}>
              Thử thay đổi bộ lọc hoặc cấp tài khoản sinh viên mới.
            </p>
          </div>
        ) : (
          <table className="table">
            <thead>
              <tr>
                <th>Họ tên & Email</th>
                <th style={{ width: '130px', textAlign: 'center' }}>Vai trò</th>
                <th style={{ width: '150px', textAlign: 'center' }}>Trạng thái</th>
                <th style={{ width: '160px', textAlign: 'center' }}>Bảo mật</th>
                <th style={{ width: '150px' }}>Ngày tạo</th>
                <th style={{ width: '220px', textAlign: 'right' }}>Thao tác</th>
              </tr>
            </thead>
            <tbody>
              {users.map((u) => {
                const isActive = u.status === 'active';
                const isAdmin = u.role === 'admin';

                return (
                  <tr key={u.id}>
                    <td>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
                        <div
                          style={{
                            width: '40px',
                            height: '40px',
                            borderRadius: '12px',
                            background: isAdmin ? 'var(--primary-gradient)' : 'var(--bg-subtle)',
                            color: isAdmin ? 'white' : 'var(--primary)',
                            display: 'flex',
                            alignItems: 'center',
                            justifyContent: 'center',
                            fontWeight: 800,
                            fontSize: '0.95rem',
                          }}
                        >
                          {u.displayName ? u.displayName.charAt(0).toUpperCase() : 'U'}
                        </div>
                        <div>
                          <div style={{ fontWeight: 700, color: 'var(--text-main)', fontSize: '0.95rem' }}>
                            {u.displayName}
                          </div>
                          <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                            {u.email}
                          </div>
                        </div>
                      </div>
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      {isAdmin ? (
                        <span className="badge badge-primary">Quản trị viên</span>
                      ) : u.role === 'lecturer' ? (
                        <span className="badge" style={{ backgroundColor: '#ecfdf5', color: '#047857' }}>
                          Khoa Ngoại ngữ
                        </span>
                      ) : (
                        <span className="badge" style={{ backgroundColor: 'var(--accent-sky-light)', color: 'var(--accent-sky)' }}>
                          Sinh viên
                        </span>
                      )}
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      {isActive ? (
                        <span className="badge badge-published">Hoạt động</span>
                      ) : (
                        <span className="badge badge-danger">Đã khóa</span>
                      )}
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      {u.mustChangePassword ? (
                        <span className="badge badge-draft" title="Chưa đổi mật khẩu lần đầu">
                          Chưa đổi MK
                        </span>
                      ) : (
                        <span className="badge" style={{ backgroundColor: '#f1f5f9', color: 'var(--text-muted)' }}>
                          Bình thường
                        </span>
                      )}
                    </td>
                    <td style={{ fontSize: '0.825rem', color: 'var(--text-muted)' }}>
                      {new Date(u.createdAt).toLocaleDateString('vi-VN')}
                    </td>
                    <td style={{ textAlign: 'right' }}>
                      {!isAdmin && (
                        <div style={{ display: 'inline-flex', alignItems: 'center', gap: '8px' }}>
                          <button
                            onClick={() => setResetTarget(u)}
                            className="btn btn-secondary btn-sm"
                            title="Đặt lại mật khẩu"
                          >
                            <KeyRound size={14} />
                            <span>Đặt lại MK</span>
                          </button>

                          {isActive ? (
                            <button
                              onClick={() => setStatusTarget({ user: u, nextStatus: 'disabled' })}
                              className="btn btn-danger btn-sm"
                              title="Khóa tài khoản"
                            >
                              <Ban size={14} />
                              <span>Khóa</span>
                            </button>
                          ) : (
                            <button
                              onClick={() => setStatusTarget({ user: u, nextStatus: 'active' })}
                              className="btn btn-success btn-sm"
                              title="Mở khóa tài khoản"
                            >
                              <CheckCircle2 size={14} />
                              <span>Mở</span>
                            </button>
                          )}
                        </div>
                      )}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        )}
      </div>

      {/* MODAL CẤP TÀI KHOẢN MỚI */}
      <Modal
        isOpen={isCreateOpen}
        onClose={() => !createSubmitting && setIsCreateOpen(false)}
        title="Cấp Tài khoản mới"
      >
        <form onSubmit={handleCreateStudent}>
          {createError && (
            <div className="alert alert-error">
              <AlertCircle size={18} />
              <span>{createError}</span>
            </div>
          )}

          <div className="form-group">
            <label className="form-label form-label-required">Vai trò tài khoản</label>
            <select
              value={newRole}
              onChange={(e) => setNewRole(e.target.value)}
              className="form-control"
            >
              <option value="student">Sinh viên (Ứng dụng học tập Mobile)</option>
              <option value="lecturer">Khoa Ngoại ngữ (Biên soạn &amp; Kiểm duyệt học liệu Web)</option>
            </select>
          </div>

          <div className="form-group">
            <label className="form-label form-label-required">Họ và tên</label>
            <input
              type="text"
              placeholder={newRole === 'lecturer' ? 'VD: Khoa Ngoại ngữ - Giảng viên A' : 'VD: Đặng Thành Đạt'}
              value={newName}
              onChange={(e) => setNewName(e.target.value)}
              className="form-control"
              required
            />
          </div>

          <div className="form-group">
            <label className="form-label form-label-required">Email đăng nhập</label>
            <input
              type="email"
              placeholder={newRole === 'lecturer' ? 'VD: giangvien@archy.edu.vn' : 'VD: dat_2251220273@dau.edu.vn'}
              value={newEmail}
              onChange={(e) => setNewEmail(e.target.value)}
              className="form-control"
              required
            />
            <div className="form-hint">
              Hệ thống sẽ tự động sinh mật khẩu ngẫu nhiên an toàn dùng một lần.
            </div>
          </div>

          <div className="modal-footer" style={{ margin: '-28px -28px -28px -28px', marginTop: '16px' }}>
            <button
              type="button"
              onClick={() => setIsCreateOpen(false)}
              className="btn btn-secondary"
              disabled={createSubmitting}
            >
              Hủy
            </button>
            <button type="submit" className="btn btn-primary" disabled={createSubmitting}>
              {createSubmitting ? 'Đang tạo...' : 'Tạo tài khoản'}
            </button>
          </div>
        </form>
      </Modal>

      {/* MODAL HIỂN THỊ MẬT KHẨU TẠM THỜI (MỘT LẦN DUY NHẤT) */}
      {createdResult && (
        <Modal
          isOpen={Boolean(createdResult)}
          onClose={() => setCreatedResult(null)}
          title="Thông tin Tài khoản & Mật khẩu tạm"
        >
          <div style={{ textAlign: 'center', marginBottom: '20px' }}>
            <div
              style={{
                width: '56px',
                height: '56px',
                borderRadius: '50%',
                background: 'var(--success-light)',
                color: 'var(--success)',
                display: 'inline-flex',
                alignItems: 'center',
                justifyContent: 'center',
                marginBottom: '12px',
              }}
            >
              <CheckCircle2 size={32} />
            </div>
            <h3 style={{ fontSize: '1.25rem', fontWeight: 800, color: 'var(--text-main)', marginBottom: '6px' }}>
              {createdResult.type === 'create' ? 'Cấp tài khoản thành công!' : 'Đặt lại mật khẩu thành công!'}
            </h3>
            <p style={{ fontSize: '0.875rem', color: 'var(--text-muted)' }}>
              Hãy gửi mật khẩu này cho sinh viên. Mật khẩu này chỉ hiển thị một lần duy nhất tại đây.
            </p>
          </div>

          <div
            style={{
              padding: '20px',
              background: 'var(--bg-subtle)',
              borderRadius: 'var(--radius-lg)',
              border: '1.5px solid var(--border)',
              marginBottom: '20px',
            }}
          >
            <div style={{ marginBottom: '12px' }}>
              <div style={{ fontSize: '0.75rem', fontWeight: 700, color: 'var(--text-muted)' }}>HỌ VÀ TÊN</div>
              <div style={{ fontSize: '1rem', fontWeight: 700, color: 'var(--text-main)' }}>
                {createdResult.displayName}
              </div>
            </div>

            <div style={{ marginBottom: '16px' }}>
              <div style={{ fontSize: '0.75rem', fontWeight: 700, color: 'var(--text-muted)' }}>EMAIL ĐĂNG NHẬP</div>
              <div style={{ fontSize: '0.95rem', fontWeight: 600, color: 'var(--primary)' }}>
                {createdResult.email}
              </div>
            </div>

            <div>
              <div style={{ fontSize: '0.75rem', fontWeight: 700, color: 'var(--text-muted)', marginBottom: '6px' }}>
                MẬT KHẨU TẠM THỜI
              </div>
              <div style={{ display: 'flex', gap: '8px' }}>
                <input
                  type="text"
                  readOnly
                  value={createdResult.temporaryPassword}
                  className="form-control"
                  style={{
                    fontFamily: 'monospace',
                    fontSize: '1.1rem',
                    fontWeight: 700,
                    letterSpacing: '1px',
                    backgroundColor: 'white',
                  }}
                />
                <button
                  type="button"
                  onClick={handleCopyPassword}
                  className="btn btn-primary"
                  style={{ minWidth: '110px' }}
                >
                  {copied ? <Check size={16} /> : <Copy size={16} />}
                  <span>{copied ? 'Đã sao chép' : 'Sao chép'}</span>
                </button>
              </div>
            </div>
          </div>

          <div style={{ textAlign: 'center' }}>
            <button onClick={() => setCreatedResult(null)} className="btn btn-secondary" style={{ width: '100%' }}>
              Tôi đã lưu mật khẩu, đóng cửa sổ này
            </button>
          </div>
        </Modal>
      )}

      {/* MODAL XÁC NHẬN KHÓA / MỞ KHÓA TÀI KHOẢN */}
      {statusTarget && (
        <Modal
          isOpen={Boolean(statusTarget)}
          onClose={() => !statusSubmitting && setStatusTarget(null)}
          title={statusTarget.nextStatus === 'disabled' ? 'Khóa tài khoản sinh viên' : 'Mở khóa tài khoản'}
        >
          <p style={{ color: 'var(--text-muted)', fontSize: '0.925rem', marginBottom: '24px', lineHeight: 1.5 }}>
            Bạn có chắc chắn muốn {statusTarget.nextStatus === 'disabled' ? 'khóa' : 'mở khóa'} tài khoản của sinh viên{' '}
            <strong>{statusTarget.user.displayName}</strong> ({statusTarget.user.email})?
          </p>

          <div className="modal-footer" style={{ margin: '-28px -28px -28px -28px' }}>
            <button
              onClick={() => setStatusTarget(null)}
              className="btn btn-secondary"
              disabled={statusSubmitting}
            >
              Hủy
            </button>
            <button
              onClick={handleConfirmStatusChange}
              className={`btn ${statusTarget.nextStatus === 'disabled' ? 'btn-danger' : 'btn-success'}`}
              disabled={statusSubmitting}
            >
              {statusSubmitting ? 'Đang xử lý...' : 'Xác nhận'}
            </button>
          </div>
        </Modal>
      )}

      {/* MODAL XÁC NHẬN ĐẶT LẠI MẬT KHẨU */}
      {resetTarget && (
        <Modal
          isOpen={Boolean(resetTarget)}
          onClose={() => !resetSubmitting && setResetTarget(null)}
          title="Đặt lại mật khẩu sinh viên"
        >
          <p style={{ color: 'var(--text-muted)', fontSize: '0.925rem', marginBottom: '24px', lineHeight: 1.5 }}>
            Hệ thống sẽ tạo một mật khẩu ngẫu nhiên mới cho sinh viên{' '}
            <strong>{resetTarget.displayName}</strong>. Tất cả các phiên đăng nhập cũ sẽ bị thu hồi.
          </p>

          <div className="modal-footer" style={{ margin: '-28px -28px -28px -28px' }}>
            <button
              onClick={() => setResetTarget(null)}
              className="btn btn-secondary"
              disabled={resetSubmitting}
            >
              Hủy
            </button>
            <button
              onClick={handleConfirmResetPassword}
              className="btn btn-primary"
              disabled={resetSubmitting}
            >
              {resetSubmitting ? 'Đang tạo mật khẩu...' : 'Xác nhận đặt lại'}
            </button>
          </div>
        </Modal>
      )}
    </div>
  );
}
