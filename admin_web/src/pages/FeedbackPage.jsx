import React, { useEffect, useState, useCallback } from 'react';
import {
  MessageSquareText,
  Search,
  CheckCircle2,
  Clock,
  Star,
  RefreshCw,
  Calendar,
  Send,
  Inbox,
  Bug,
  Palette,
  BookOpen,
  Lightbulb,
  Image as ImageIcon,
  XCircle,
  MapPin,
  ShieldCheck,
  Filter,
  X,
} from 'lucide-react';
import { api } from '../core/api/client';

const CATEGORY_META = {
  bug: { label: 'Báo lỗi app', badgeClass: 'badge-danger', icon: Bug },
  ux: { label: 'Giao diện / UX', badgeClass: 'badge-violet', icon: Palette },
  content: { label: 'Bài học / Audio', badgeClass: 'badge-sky', icon: BookOpen },
  feature: { label: 'Đề xuất cải tiến', badgeClass: 'badge-primary', icon: Lightbulb },
};

const STATUS_META = {
  new: { label: 'Mới tiếp nhận', color: '#dc2626', bg: '#fef2f2', border: '#fecaca' },
  in_review: { label: 'Đang xử lý', color: '#d97706', bg: '#fffbeb', border: '#fde68a' },
  resolved: { label: 'Đã khắc phục', color: '#059669', bg: '#ecfdf5', border: '#a7f3d0' },
  dismissed: { label: 'Đã đóng', color: '#64748b', bg: '#f1f5f9', border: '#cbd5e1' },
};

function getInitials(name, email) {
  const src = (name || email || 'SV').trim();
  const parts = src.split(/\s+/).filter(Boolean);
  if (parts.length >= 2) {
    return `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase();
  }
  return src.slice(0, 2).toUpperCase();
}

export default function FeedbackPage() {
  const [feedbacks, setFeedbacks] = useState([]);
  const [stats, setStats] = useState({ total: 0, newCount: 0, inReviewCount: 0, resolvedCount: 0, avgRating: null });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [successMessage, setSuccessMessage] = useState(null);

  const [searchQuery, setSearchQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [categoryFilter, setCategoryFilter] = useState('');

  // Inline reply state per feedback ID
  const [replyDrafts, setReplyDrafts] = useState({});
  const [statusDrafts, setStatusDrafts] = useState({});
  const [savingId, setSavingId] = useState(null);

  const loadFeedbacks = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const qs = new URLSearchParams();
      if (statusFilter) qs.set('status', statusFilter);
      if (categoryFilter) qs.set('category', categoryFilter);
      if (searchQuery.trim()) qs.set('q', searchQuery.trim());
      const res = await api.get(`/admin/feedback${qs.toString() ? `?${qs.toString()}` : ''}`);
      const payload = res.data || {};
      const items = payload.items || [];
      setFeedbacks(items);
      setStats(payload.stats || { total: 0, newCount: 0, inReviewCount: 0, resolvedCount: 0, avgRating: null });

      const nextReplies = {};
      const nextStatuses = {};
      items.forEach((f) => {
        nextReplies[f.id] = f.adminReply || '';
        nextStatuses[f.id] = f.status || 'new';
      });
      setReplyDrafts(nextReplies);
      setStatusDrafts(nextStatuses);
    } catch (err) {
      setError(err.message || 'Không thể tải danh sách phản hồi sinh viên.');
    } finally {
      setLoading(false);
    }
  }, [statusFilter, categoryFilter, searchQuery]);

  useEffect(() => {
    loadFeedbacks();
  }, [loadFeedbacks]);

  async function handleSaveResponse(fbId, overrideStatus) {
    setSavingId(fbId);
    setError(null);
    try {
      const targetStatus = overrideStatus || statusDrafts[fbId] || 'in_review';
      const replyText = replyDrafts[fbId] || '';
      await api.patch(`/admin/feedback/${fbId}`, {
        status: targetStatus,
        adminReply: replyText,
      });
      setSuccessMessage('Đã lưu phản hồi và cập nhật trạng thái thành công!');
      setTimeout(() => setSuccessMessage(null), 3500);
      await loadFeedbacks();
    } catch (err) {
      setError(err.message || 'Lỗi khi cập nhật phản hồi.');
    } finally {
      setSavingId(null);
    }
  }

  function formatDate(iso) {
    if (!iso) return '';
    try {
      return new Date(iso).toLocaleString('vi-VN', {
        day: '2-digit',
        month: '2-digit',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
      });
    } catch {
      return iso;
    }
  }

  const pendingCount = (stats.newCount || 0) + (stats.inReviewCount || 0);
  const hasActiveFilters = Boolean(searchQuery.trim() || statusFilter || categoryFilter);

  return (
    <div>
      {/* Page Header */}
      <div className="page-header">
        <div>
          <h1 className="page-title">
            <MessageSquareText size={28} color="var(--primary)" />
            <span>Phản hồi &amp; Đề xuất cải tiến từ Sinh viên</span>
          </h1>
          <p className="page-subtitle">
            Tiếp nhận báo lỗi ứng dụng, góp ý trải nghiệm, học liệu và gửi phản hồi trực tiếp tới ứng dụng sinh viên.
          </p>
        </div>
        <button className="btn btn-secondary btn-sm" onClick={loadFeedbacks} disabled={loading}>
          <RefreshCw size={15} className={loading ? 'spin' : ''} />
          <span>Làm mới</span>
        </button>
      </div>

      {/* 4 Balanced KPI Stat Cards */}
      <div className="stats-grid" style={{ marginBottom: '22px' }}>
        <div className="stat-card">
          <div className="stat-icon" style={{ background: 'var(--primary-light)', color: 'var(--primary)' }}>
            <MessageSquareText size={22} />
          </div>
          <div>
            <div className="stat-value">{stats.total}</div>
            <div className="stat-label">Tổng phản hồi</div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon" style={{ background: '#fffbeb', color: '#d97706' }}>
            <Clock size={22} />
          </div>
          <div>
            <div className="stat-value">{pendingCount}</div>
            <div className="stat-label">Đang chờ xử lý</div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon" style={{ background: '#ecfdf5', color: '#059669' }}>
            <CheckCircle2 size={22} />
          </div>
          <div>
            <div className="stat-value">{stats.resolvedCount}</div>
            <div className="stat-label">Đã khắc phục</div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon" style={{ background: '#fefce8', color: '#eab308' }}>
            <Star size={22} fill="#eab308" />
          </div>
          <div>
            <div className="stat-value">
              {stats.avgRating ? `${stats.avgRating}/5` : '—'}
            </div>
            <div className="stat-label">Điểm hài lòng TB</div>
          </div>
        </div>
      </div>

      {/* Alerts */}
      {successMessage && (
        <div className="alert alert-success" style={{ marginBottom: '16px' }}>
          <CheckCircle2 size={18} />
          <span>{successMessage}</span>
        </div>
      )}
      {error && (
        <div className="alert alert-error" style={{ marginBottom: '16px' }}>
          <XCircle size={18} />
          <span>{error}</span>
        </div>
      )}

      {/* Filter Toolbar — synced with AuditLogsPage & UsersPage */}
      <div className="card" style={{ marginBottom: '20px', padding: '16px 20px' }}>
        <div style={{ display: 'flex', gap: '12px', flexWrap: 'wrap', alignItems: 'center' }}>
          <div style={{ position: 'relative', flex: '1 1 280px' }}>
            <Search
              size={16}
              style={{
                position: 'absolute',
                left: '13px',
                top: '50%',
                transform: 'translateY(-50%)',
                color: 'var(--text-dim)',
                pointerEvents: 'none',
              }}
            />
            <input
              type="text"
              className="form-control"
              style={{ paddingLeft: '38px', paddingRight: searchQuery ? '34px' : '14px' }}
              placeholder="Tìm theo tên sinh viên, email, tiêu đề hoặc nội dung..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
            />
            {searchQuery && (
              <button
                type="button"
                onClick={() => setSearchQuery('')}
                aria-label="Xóa tìm kiếm"
                style={{
                  position: 'absolute',
                  right: '10px',
                  top: '50%',
                  transform: 'translateY(-50%)',
                  border: 'none',
                  background: 'transparent',
                  color: 'var(--text-muted)',
                  cursor: 'pointer',
                  display: 'flex',
                  padding: '2px',
                }}
              >
                <X size={15} />
              </button>
            )}
          </div>

          <div style={{ display: 'inline-flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
            <span style={{ display: 'inline-flex', alignItems: 'center', gap: '5px', fontSize: '0.84rem', fontWeight: 600, color: 'var(--text-muted)' }}>
              <Filter size={15} />
              Lọc:
            </span>

            <select
              className="form-control"
              style={{ width: '195px' }}
              value={categoryFilter}
              onChange={(e) => setCategoryFilter(e.target.value)}
            >
              <option value="">Tất cả phân loại</option>
              <option value="bug">Báo lỗi app</option>
              <option value="ux">Giao diện / UX</option>
              <option value="content">Bài học / Audio</option>
              <option value="feature">Đề xuất cải tiến</option>
            </select>

            <select
              className="form-control"
              style={{ width: '185px' }}
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
            >
              <option value="">Tất cả trạng thái</option>
              <option value="new">Mới tiếp nhận</option>
              <option value="in_review">Đang xử lý</option>
              <option value="resolved">Đã khắc phục</option>
              <option value="dismissed">Đã đóng</option>
            </select>

            {hasActiveFilters && (
              <button
                type="button"
                className="btn btn-secondary btn-sm"
                onClick={() => {
                  setSearchQuery('');
                  setCategoryFilter('');
                  setStatusFilter('');
                }}
              >
                <X size={14} />
                Xóa lọc
              </button>
            )}
          </div>
        </div>
      </div>

      {/* Feedback List */}
      {loading ? (
        <div className="card" style={{ textAlign: 'center', padding: '56px 20px', color: 'var(--text-muted)' }}>
          <RefreshCw size={28} className="spin" style={{ marginBottom: '12px', color: 'var(--primary)' }} />
          <div style={{ fontWeight: 600 }}>Đang tải danh sách phản hồi từ sinh viên...</div>
        </div>
      ) : feedbacks.length === 0 ? (
        <div className="card" style={{ textAlign: 'center', padding: '56px 20px', color: 'var(--text-muted)' }}>
          <Inbox size={44} style={{ opacity: 0.45, marginBottom: '12px', color: 'var(--primary)' }} />
          <h3 style={{ margin: '0 0 6px', fontSize: '1.08rem', color: 'var(--text-main)' }}>
            {hasActiveFilters ? 'Không tìm thấy phản hồi phù hợp' : 'Chưa có phản hồi nào'}
          </h3>
          <p style={{ margin: 0, fontSize: '0.9rem' }}>
            {hasActiveFilters
              ? 'Hãy thử thay đổi từ khóa tìm kiếm hoặc bộ lọc trạng thái.'
              : 'Khi sinh viên gửi góp ý hoặc báo lỗi từ ứng dụng Archy, nội dung sẽ hiển thị ngay tại đây.'}
          </p>
        </div>
      ) : (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
          {feedbacks.map((fb) => {
            const cat = CATEGORY_META[fb.category] || CATEGORY_META.bug;
            const st = STATUS_META[fb.status] || STATUS_META.new;
            const CatIcon = cat.icon;
            const isSaving = savingId === fb.id;
            const initials = getInitials(fb.studentName, fb.studentEmail);

            return (
              <div
                key={fb.id}
                className="card"
                style={{
                  padding: '22px 24px',
                  borderLeft: `4px solid ${st.color}`,
                }}
              >
                {/* Header Row: Student Identity + Badges */}
                <div
                  style={{
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    gap: '12px',
                    flexWrap: 'wrap',
                    paddingBottom: '14px',
                    marginBottom: '14px',
                    borderBottom: '1px solid var(--border-subtle)',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
                    <div
                      style={{
                        width: '38px',
                        height: '38px',
                        borderRadius: '12px',
                        background: 'var(--primary-light)',
                        color: 'var(--primary)',
                        border: '1px solid var(--primary-border)',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        fontWeight: 800,
                        fontSize: '0.82rem',
                        flexShrink: 0,
                      }}
                    >
                      {initials}
                    </div>
                    <div>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                        <span style={{ fontWeight: 700, fontSize: '0.93rem', color: 'var(--text-main)' }}>
                          {fb.studentName}
                        </span>
                        <span style={{ fontSize: '0.82rem', color: 'var(--text-muted)' }}>
                          {fb.studentEmail}
                        </span>
                      </div>
                      <div style={{ display: 'inline-flex', alignItems: 'center', gap: '5px', fontSize: '0.78rem', color: 'var(--text-dim)', marginTop: '2px' }}>
                        <Calendar size={12} />
                        <span>Gửi lúc {formatDate(fb.createdAt)}</span>
                      </div>
                    </div>
                  </div>

                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                    <span className={`badge ${cat.badgeClass}`}>
                      <CatIcon size={13} />
                      {cat.label}
                    </span>
                    <span
                      className="badge"
                      style={{
                        color: st.color,
                        background: st.bg,
                        border: `1px solid ${st.border}`,
                      }}
                    >
                      {st.label}
                    </span>
                    {fb.rating ? (
                      <span
                        className="badge"
                        style={{
                          background: '#fffbeb',
                          color: '#b45309',
                          border: '1px solid #fde68a',
                        }}
                      >
                        <Star size={12} fill="#f59e0b" color="#f59e0b" />
                        {fb.rating}/5
                      </span>
                    ) : null}
                  </div>
                </div>

                {/* Body: Title, Context Chip, Content */}
                <h3 style={{ margin: '0 0 8px', fontSize: '1.05rem', fontWeight: 700, color: 'var(--text-main)' }}>
                  {fb.title}
                </h3>

                {fb.screenContext ? (
                  <div style={{ marginBottom: '10px' }}>
                    <span
                      style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '5px',
                        padding: '4px 10px',
                        borderRadius: '8px',
                        background: 'var(--bg-subtle)',
                        border: '1px solid var(--border)',
                        fontSize: '0.78rem',
                        fontWeight: 600,
                        color: 'var(--text-muted)',
                      }}
                    >
                      <MapPin size={13} color="var(--primary)" />
                      Vị trí: <strong style={{ color: 'var(--text-main)' }}>{fb.screenContext}</strong>
                    </span>
                  </div>
                ) : null}

                <p style={{ margin: '0 0 14px', fontSize: '0.93rem', color: '#334155', lineHeight: 1.65, whiteSpace: 'pre-wrap' }}>
                  {fb.content}
                </p>

                {fb.screenshotUrl ? (
                  <div style={{ marginBottom: '14px' }}>
                    <a
                      href={fb.screenshotUrl}
                      target="_blank"
                      rel="noreferrer"
                      className="btn btn-outline-primary btn-sm"
                    >
                      <ImageIcon size={15} />
                      Xem ảnh đính kèm của sinh viên
                    </a>
                  </div>
                ) : null}

                {/* Admin Response Box */}
                <div
                  style={{
                    background: '#f8fafc',
                    border: '1px solid var(--border)',
                    borderRadius: '14px',
                    padding: '16px',
                  }}
                >
                  <div
                    style={{
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      gap: '10px',
                      flexWrap: 'wrap',
                      marginBottom: '10px',
                    }}
                  >
                    <div style={{ display: 'inline-flex', alignItems: 'center', gap: '6px', fontSize: '0.84rem', fontWeight: 700, color: 'var(--text-main)' }}>
                      <ShieldCheck size={16} color="var(--primary)" />
                      <span>Phản hồi của Ban quản trị</span>
                    </div>
                    {fb.resolverName && fb.resolvedAt ? (
                      <div style={{ fontSize: '0.77rem', color: 'var(--text-muted)' }}>
                        Cập nhật bởi <strong>{fb.resolverName}</strong> · {formatDate(fb.resolvedAt)}
                      </div>
                    ) : null}
                  </div>

                  <textarea
                    className="form-control"
                    rows={2}
                    style={{ minHeight: '76px', background: '#ffffff', marginBottom: '12px' }}
                    placeholder="Nhập phản hồi gửi lại sinh viên (ví dụ: Cảm ơn bạn! Đội ngũ đã ghi nhận và sẽ khắc phục trong bản cập nhật tới)..."
                    value={replyDrafts[fb.id] ?? ''}
                    onChange={(e) => setReplyDrafts((prev) => ({ ...prev, [fb.id]: e.target.value }))}
                  />

                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '12px', flexWrap: 'wrap' }}>
                    <div style={{ display: 'inline-flex', alignItems: 'center', gap: '8px' }}>
                      <span style={{ fontSize: '0.82rem', fontWeight: 600, color: 'var(--text-muted)' }}>
                        Trạng thái xử lý:
                      </span>
                      <select
                        className="form-control"
                        style={{ width: '175px', padding: '8px 12px', fontSize: '0.86rem' }}
                        value={statusDrafts[fb.id] ?? fb.status}
                        onChange={(e) => setStatusDrafts((prev) => ({ ...prev, [fb.id]: e.target.value }))}
                      >
                        <option value="new">Mới tiếp nhận</option>
                        <option value="in_review">Đang xử lý</option>
                        <option value="resolved">Đã khắc phục</option>
                        <option value="dismissed">Đã đóng</option>
                      </select>
                    </div>

                    <button
                      type="button"
                      className="btn btn-primary btn-sm"
                      onClick={() => handleSaveResponse(fb.id)}
                      disabled={isSaving}
                      style={{ padding: '9px 18px' }}
                    >
                      {isSaving ? <RefreshCw size={15} className="spin" /> : <Send size={15} />}
                      <span>Lưu phản hồi</span>
                    </button>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
}
