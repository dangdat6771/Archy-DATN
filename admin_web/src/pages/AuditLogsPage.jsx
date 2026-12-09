import React, { useEffect, useState } from 'react';
import {
  ShieldCheck,
  RefreshCw,
  AlertCircle,
  Clock,
  UserCheck,
  Filter,
} from 'lucide-react';
import { api } from '../core/api/client';

const ROLE_LABELS = {
  admin: { label: 'Quản trị hệ thống', bg: 'var(--primary-light)', color: 'var(--primary)' },
  lecturer: { label: 'Khoa Ngoại ngữ', bg: '#ecfdf5', color: '#047857' },
  student: { label: 'Sinh viên', bg: 'var(--accent-sky-light)', color: 'var(--accent-sky)' },
};

const ACTION_LABELS = {
  'user.create': 'Cấp tài khoản',
  'user.disable': 'Khóa tài khoản',
  'user.enable': 'Mở khóa tài khoản',
  'user.update': 'Cập nhật tài khoản',
  'user.reset_password': 'Đặt lại mật khẩu',
  'ai.settings.update': 'Cập nhật cấu hình AI',
  'content.publish': 'Duyệt & Công bố học liệu',
  'content.reject': 'Yêu cầu chỉnh sửa học liệu',
  'content.hide': 'Ẩn học liệu',
  'content.submit_review': 'Gửi kiểm duyệt học liệu',
};

export default function AuditLogsPage() {
  const [items, setItems] = useState([]);
  const [pagination, setPagination] = useState({ page: 1, limit: 25, total: 0, totalPages: 1 });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const [roleFilter, setRoleFilter] = useState('');
  const [actionFilter, setActionFilter] = useState('');

  async function fetchLogs(page = 1) {
    try {
      setLoading(true);
      setError(null);
      let query = `/admin/governance/audit-logs?page=${page}&limit=25`;
      if (roleFilter) query += `&role=${encodeURIComponent(roleFilter)}`;
      if (actionFilter) query += `&action=${encodeURIComponent(actionFilter)}`;

      const res = await api.get(query);
      const list = Array.isArray(res?.data) ? res.data : (res?.data?.items || []);
      const meta = res?.meta || res?.data?.pagination || { page: 1, limit: 25, total: list.length, totalPages: 1 };
      setItems(list);
      setPagination(meta);
    } catch (err) {
      setError(err.message || 'Không thể tải nhật ký kiểm toán');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchLogs(1);
  }, [roleFilter, actionFilter]);

  return (
    <div>
      <div className="page-header">
        <div>
          <h1 className="page-title">
            <ShieldCheck size={28} color="var(--primary)" />
            <span>Nhật ký Kiểm toán Hệ thống (Audit Logs)</span>
          </h1>
          <p className="page-subtitle">
            Ghi nhận minh bạch mọi thao tác nhạy cảm của Quản trị viên và Khoa Ngoại ngữ để đối soát và bảo mật.
          </p>
        </div>
        <button
          onClick={() => fetchLogs(pagination.page)}
          className="btn btn-secondary btn-sm"
          disabled={loading}
        >
          <RefreshCw size={15} className={loading ? 'spin' : ''} />
          <span>Làm mới</span>
        </button>
      </div>

      {error && (
        <div className="alert alert-error">
          <AlertCircle size={18} />
          <span>{error}</span>
        </div>
      )}

      {/* Bộ lọc */}
      <div className="card" style={{ marginBottom: '20px', padding: '16px 20px' }}>
        <div className="filter-bar" style={{ margin: 0 }}>
          <div className="filter-group">
            <div style={{ display: 'inline-flex', alignItems: 'center', gap: '6px', color: 'var(--text-muted)', fontSize: '0.85rem', fontWeight: 600 }}>
              <Filter size={16} />
              <span>Bộ lọc:</span>
            </div>

            <select
              value={roleFilter}
              onChange={(e) => setRoleFilter(e.target.value)}
              className="form-control"
              style={{ width: '190px' }}
            >
              <option value="">Tất cả vai trò</option>
              <option value="admin">Quản trị hệ thống</option>
              <option value="lecturer">Khoa Ngoại ngữ</option>
            </select>

            <select
              value={actionFilter}
              onChange={(e) => setActionFilter(e.target.value)}
              className="form-control"
              style={{ width: '220px' }}
            >
              <option value="">Tất cả hành động</option>
              <option value="user.">Quản lý tài khoản (user.*)</option>
              <option value="ai.">Cấu hình AI (ai.*)</option>
              <option value="content.">Kiểm duyệt học liệu (content.*)</option>
            </select>
          </div>

          <div style={{ fontSize: '0.825rem', color: 'var(--text-muted)', fontWeight: 600 }}>
            Tổng số bản ghi: <strong style={{ color: 'var(--text-main)' }}>{pagination.total}</strong>
          </div>
        </div>
      </div>

      {/* Bảng nhật ký */}
      <div className="card table-container">
        {loading && items.length === 0 ? (
          <div style={{ padding: '60px', textAlign: 'center', color: 'var(--text-muted)' }}>
            <RefreshCw size={28} className="spin" style={{ display: 'inline-block', marginBottom: '12px', color: 'var(--primary)' }} />
            <p style={{ fontWeight: 600 }}>Đang tải nhật ký kiểm toán...</p>
          </div>
        ) : items.length === 0 ? (
          <div style={{ padding: '60px', textAlign: 'center' }}>
            <ShieldCheck size={48} style={{ marginBottom: '14px', color: 'var(--text-dim)', opacity: 0.6 }} />
            <h3 style={{ fontSize: '1.1rem', fontWeight: 700, color: 'var(--text-main)', marginBottom: '6px' }}>
              Chưa có bản ghi nhật ký nào
            </h3>
            <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem' }}>
              Các thao tác cấp tài khoản, đổi cấu hình AI hoặc duyệt nội dung sẽ tự động được ghi lại tại đây.
            </p>
          </div>
        ) : (
          <table className="table">
            <thead>
              <tr>
                <th style={{ width: '175px' }}>Thời gian</th>
                <th style={{ width: '210px' }}>Người thực hiện</th>
                <th style={{ width: '145px', textAlign: 'center' }}>Vai trò</th>
                <th style={{ width: '200px' }}>Hành động</th>
                <th>Chi tiết thao tác</th>
              </tr>
            </thead>
            <tbody>
              {items.map((log) => {
                const roleBadge = ROLE_LABELS[log.actorRole] || {
                  label: log.actorRole || 'Hệ thống',
                  bg: '#f1f5f9',
                  color: 'var(--text-muted)',
                };
                const actionText = ACTION_LABELS[log.action] || log.action;

                return (
                  <tr key={log.id}>
                    <td style={{ fontSize: '0.82rem', color: 'var(--text-muted)', whiteSpace: 'nowrap' }}>
                      <div style={{ display: 'inline-flex', alignItems: 'center', gap: '6px' }}>
                        <Clock size={14} />
                        <span>{new Date(log.createdAt).toLocaleString('vi-VN')}</span>
                      </div>
                    </td>
                    <td>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                        <UserCheck size={15} color="var(--primary)" />
                        <span style={{ fontWeight: 600, fontSize: '0.875rem', color: 'var(--text-main)' }}>
                          {log.actorEmail || 'Hệ thống'}
                        </span>
                      </div>
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      <span
                        className="badge"
                        style={{ backgroundColor: roleBadge.bg, color: roleBadge.color }}
                      >
                        {roleBadge.label}
                      </span>
                    </td>
                    <td>
                      <div style={{ fontWeight: 700, fontSize: '0.85rem', color: 'var(--text-main)' }}>
                        {actionText}
                      </div>
                      <div style={{ fontSize: '0.75rem', color: 'var(--text-dim)', fontFamily: 'monospace' }}>
                        {log.action}
                      </div>
                    </td>
                    <td>
                      <div style={{ fontSize: '0.875rem', color: 'var(--text-main)' }}>
                        {log.summary || '—'}
                      </div>
                      {log.resourceType && (
                        <div style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginTop: '2px' }}>
                          Đối tượng: <strong>{log.resourceType}</strong>
                          {log.resourceId ? ` (${String(log.resourceId).slice(0, 8)}...)` : ''}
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

      {/* Phân trang */}
      {pagination.totalPages > 1 && (
        <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '8px', marginTop: '16px' }}>
          <button
            className="btn btn-secondary btn-sm"
            disabled={pagination.page <= 1 || loading}
            onClick={() => fetchLogs(pagination.page - 1)}
          >
            Trang trước
          </button>
          <span style={{ alignSelf: 'center', fontSize: '0.85rem', color: 'var(--text-muted)', padding: '0 8px' }}>
            Trang {pagination.page} / {pagination.totalPages}
          </span>
          <button
            className="btn btn-secondary btn-sm"
            disabled={pagination.page >= pagination.totalPages || loading}
            onClick={() => fetchLogs(pagination.page + 1)}
          >
            Trang sau
          </button>
        </div>
      )}
    </div>
  );
}
