import React, { useEffect, useState } from 'react';
import {
  ClipboardCheck,
  RefreshCw,
  AlertCircle,
  CheckCircle2,
  XCircle,
  EyeOff,
  Send,
  BookOpen,
  FileText,
  Layers,
} from 'lucide-react';
import { api } from '../core/api/client';
import Modal from '../components/Modal';

const STATUS_META = {
  draft: { label: 'Bản nháp', bg: '#f1f5f9', color: '#475569' },
  pending_review: { label: 'Chờ duyệt', bg: '#fef3c7', color: '#b45309' },
  published: { label: 'Đã công bố', bg: '#ecfdf5', color: '#047857' },
  rejected: { label: 'Cần sửa', bg: '#fee2e2', color: '#b91c1c' },
  hidden: { label: 'Đã ẩn', bg: '#e2e8f0', color: '#334155' },
};

const RESOURCE_META = {
  topic: { label: 'Chủ đề', icon: BookOpen, color: '#059669' },
  lesson: { label: 'Bài học', icon: FileText, color: '#4f46e5' },
  exercise: { label: 'Bài tập', icon: Layers, color: '#d97706' },
};

export default function ReviewQueuePage() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const [statusFilter, setStatusFilter] = useState('');
  const [resourceFilter, setResourceFilter] = useState('');

  // Reject note modal state
  const [rejectTarget, setRejectTarget] = useState(null);
  const [rejectNote, setRejectNote] = useState('');
  const [submittingId, setSubmittingId] = useState(null);

  async function fetchQueue() {
    try {
      setLoading(true);
      setError(null);
      let query = '/admin/governance/review-queue?limit=80';
      if (statusFilter) query += `&status=${encodeURIComponent(statusFilter)}`;
      if (resourceFilter) query += `&resourceType=${encodeURIComponent(resourceFilter)}`;

      const res = await api.get(query);
      setItems(Array.isArray(res?.data) ? res.data : (res?.data?.items || []));
    } catch (err) {
      setError(err.message || 'Không thể tải danh sách kiểm duyệt nội dung');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchQueue();
  }, [statusFilter, resourceFilter]);

  async function handleDecision(item, decision, note = '') {
    try {
      setSubmittingId(item.id);
      await api.post(`/admin/governance/review-queue/${item.resourceType}/${item.id}/decision`, {
        decision,
        note,
      });
      setRejectTarget(null);
      setRejectNote('');
      await fetchQueue();
    } catch (err) {
      alert(err.message || 'Không thể cập nhật trạng thái kiểm duyệt');
    } finally {
      setSubmittingId(null);
    }
  }

  const counts = {
    total: items.length,
    pending: items.filter((i) => i.status === 'pending_review').length,
    draft: items.filter((i) => i.status === 'draft').length,
    published: items.filter((i) => i.status === 'published').length,
  };

  return (
    <div>
      <div className="page-header">
        <div>
          <h1 className="page-title">
            <ClipboardCheck size={28} color="#059669" />
            <span>Kiểm duyệt &amp; Công bố Nội dung</span>
          </h1>
          <p className="page-subtitle">
            Quy trình kiểm duyệt học liệu của Khoa Ngoại ngữ trước khi xuất bản chính thức lên ứng dụng sinh viên.
          </p>
        </div>
        <button onClick={fetchQueue} className="btn btn-secondary btn-sm" disabled={loading}>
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

      {/* Thẻ tóm tắt */}
      <div className="stats-grid" style={{ marginBottom: '20px' }}>
        <div className="stat-card">
          <div className="stat-icon amber">
            <Send size={24} />
          </div>
          <div>
            <div className="stat-label">Đang chờ duyệt</div>
            <div className="stat-value">{counts.pending}</div>
          </div>
        </div>
        <div className="stat-card">
          <div className="stat-icon">
            <FileText size={24} />
          </div>
          <div>
            <div className="stat-label">Bản nháp</div>
            <div className="stat-value">{counts.draft}</div>
          </div>
        </div>
        <div className="stat-card">
          <div className="stat-icon emerald">
            <CheckCircle2 size={24} />
          </div>
          <div>
            <div className="stat-label">Đã công bố</div>
            <div className="stat-value">{counts.published}</div>
          </div>
        </div>
      </div>

      {/* Bộ lọc */}
      <div className="card" style={{ marginBottom: '20px', padding: '16px 20px' }}>
        <div className="filter-bar" style={{ margin: 0 }}>
          <div className="filter-group">
            <select
              value={resourceFilter}
              onChange={(e) => setResourceFilter(e.target.value)}
              className="form-control"
              style={{ width: '185px' }}
            >
              <option value="">Tất cả loại học liệu</option>
              <option value="topic">Chủ đề (Topics)</option>
              <option value="lesson">Bài học (Lessons)</option>
              <option value="exercise">Bài tập (Exercises)</option>
            </select>

            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="form-control"
              style={{ width: '200px' }}
            >
              <option value="">Tất cả trạng thái</option>
              <option value="pending_review">Chờ duyệt</option>
              <option value="draft">Bản nháp</option>
              <option value="rejected">Cần chỉnh sửa</option>
              <option value="published">Đã công bố</option>
              <option value="hidden">Đã ẩn</option>
            </select>
          </div>

          <div style={{ fontSize: '0.825rem', color: 'var(--text-muted)', fontWeight: 600 }}>
            Hiển thị: <strong style={{ color: 'var(--text-main)' }}>{items.length}</strong> mục
          </div>
        </div>
      </div>

      {/* Bảng kiểm duyệt */}
      <div className="card table-container">
        {loading && items.length === 0 ? (
          <div style={{ padding: '60px', textAlign: 'center', color: 'var(--text-muted)' }}>
            <RefreshCw size={28} className="spin" style={{ display: 'inline-block', marginBottom: '12px', color: '#059669' }} />
            <p style={{ fontWeight: 600 }}>Đang tải danh sách kiểm duyệt...</p>
          </div>
        ) : items.length === 0 ? (
          <div style={{ padding: '60px', textAlign: 'center' }}>
            <ClipboardCheck size={48} style={{ marginBottom: '14px', color: 'var(--text-dim)', opacity: 0.6 }} />
            <h3 style={{ fontSize: '1.1rem', fontWeight: 700, color: 'var(--text-main)', marginBottom: '6px' }}>
              Không có học liệu nào khớp bộ lọc
            </h3>
            <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem' }}>
              Thử đổi trạng thái lọc hoặc tạo bài học mới tại mục Quản lý Chủ đề / Bài học.
            </p>
          </div>
        ) : (
          <table className="table">
            <thead>
              <tr>
                <th style={{ width: '120px' }}>Loại</th>
                <th>Tiêu đề &amp; Ghi chú kiểm duyệt</th>
                <th style={{ width: '130px', textAlign: 'center' }}>Trạng thái</th>
                <th style={{ width: '155px' }}>Cập nhật</th>
                <th style={{ width: '280px', textAlign: 'right' }}>Quyết định kiểm duyệt</th>
              </tr>
            </thead>
            <tbody>
              {items.map((item) => {
                const statusInfo = STATUS_META[item.status] || STATUS_META.draft;
                const resInfo = RESOURCE_META[item.resourceType] || RESOURCE_META.topic;
                const ResIcon = resInfo.icon;
                const isBusy = submittingId === item.id;

                return (
                  <tr key={`${item.resourceType}-${item.id}`}>
                    <td>
                      <span
                        className="badge"
                        style={{
                          backgroundColor: '#f8fafc',
                          color: resInfo.color,
                          border: '1px solid var(--border)',
                          display: 'inline-flex',
                          alignItems: 'center',
                          gap: '5px',
                        }}
                      >
                        <ResIcon size={13} />
                        <span>{resInfo.label}</span>
                      </span>
                    </td>
                    <td>
                      <div style={{ fontWeight: 700, color: 'var(--text-main)', fontSize: '0.925rem' }}>
                        {item.title}
                      </div>
                      {item.subtitle && (
                        <div style={{ fontSize: '0.78rem', color: 'var(--text-muted)' }}>
                          {item.subtitle}
                        </div>
                      )}
                      {item.reviewNote && (
                        <div
                          style={{
                            marginTop: '6px',
                            padding: '6px 10px',
                            background: '#fff7ed',
                            border: '1px solid #fed7aa',
                            borderRadius: '8px',
                            fontSize: '0.78rem',
                            color: '#9a3412',
                          }}
                        >
                          <strong>Ghi chú duyệt:</strong> {item.reviewNote}
                        </div>
                      )}
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      <span
                        className="badge"
                        style={{ backgroundColor: statusInfo.bg, color: statusInfo.color }}
                      >
                        {statusInfo.label}
                      </span>
                    </td>
                    <td style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                      {item.updatedAt ? new Date(item.updatedAt).toLocaleString('vi-VN') : '—'}
                    </td>
                    <td style={{ textAlign: 'right' }}>
                      <div style={{ display: 'inline-flex', gap: '6px', flexWrap: 'wrap', justifyContent: 'flex-end' }}>
                        {item.status !== 'published' && (
                          <button
                            disabled={isBusy}
                            onClick={() => handleDecision(item, 'approve')}
                            className="btn btn-success btn-sm"
                            title="Duyệt và công bố lên ứng dụng sinh viên"
                          >
                            <CheckCircle2 size={14} />
                            <span>Duyệt &amp; Công bố</span>
                          </button>
                        )}

                        {item.status === 'draft' && (
                          <button
                            disabled={isBusy}
                            onClick={() => handleDecision(item, 'submit_review')}
                            className="btn btn-secondary btn-sm"
                            title="Chuyển sang hàng chờ duyệt"
                          >
                            <Send size={14} />
                            <span>Gửi duyệt</span>
                          </button>
                        )}

                        {item.status !== 'rejected' && (
                          <button
                            disabled={isBusy}
                            onClick={() => {
                              setRejectTarget(item);
                              setRejectNote(item.reviewNote || '');
                            }}
                            className="btn btn-danger btn-sm"
                            title="Yêu cầu chỉnh sửa"
                          >
                            <XCircle size={14} />
                            <span>Yêu cầu sửa</span>
                          </button>
                        )}

                        {item.status === 'published' && (
                          <button
                            disabled={isBusy}
                            onClick={() => handleDecision(item, 'hide')}
                            className="btn btn-secondary btn-sm"
                            title="Tạm ẩn khỏi ứng dụng sinh viên"
                          >
                            <EyeOff size={14} />
                            <span>Ẩn bài</span>
                          </button>
                        )}
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        )}
      </div>

      {/* Modal nhập lý do yêu cầu sửa */}
      {rejectTarget && (
        <Modal
          isOpen={Boolean(rejectTarget)}
          onClose={() => !submittingId && setRejectTarget(null)}
          title="Yêu cầu chỉnh sửa học liệu"
        >
          <p style={{ fontSize: '0.9rem', color: 'var(--text-muted)', marginBottom: '16px' }}>
            Nhập ghi chú chuyên môn cho <strong>{rejectTarget.title}</strong> để giảng viên biên soạn chỉnh sửa lại:
          </p>
          <div className="form-group">
            <label className="form-label form-label-required">Nội dung góp ý / Lý do trả về</label>
            <textarea
              rows={4}
              value={rejectNote}
              onChange={(e) => setRejectNote(e.target.value)}
              className="form-control"
              placeholder="VD: Audio đoạn 2 hơi nhỏ, cần bổ sung thuật ngữ cantilever vào phần từ vựng..."
              required
            />
          </div>
          <div className="modal-footer" style={{ margin: '-28px -28px -28px -28px', marginTop: '16px' }}>
            <button
              type="button"
              onClick={() => setRejectTarget(null)}
              className="btn btn-secondary"
              disabled={Boolean(submittingId)}
            >
              Hủy
            </button>
            <button
              type="button"
              onClick={() => handleDecision(rejectTarget, 'reject', rejectNote)}
              className="btn btn-danger"
              disabled={Boolean(submittingId) || !rejectNote.trim()}
            >
              {submittingId ? 'Đang gửi...' : 'Xác nhận trả về chỉnh sửa'}
            </button>
          </div>
        </Modal>
      )}
    </div>
  );
}
