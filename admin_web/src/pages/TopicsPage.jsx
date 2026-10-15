import React, { useState, useEffect } from 'react';
import {
  BookOpen,
  Plus,
  Search,
  Filter,
  CheckCircle,
  EyeOff,
  Edit2,
  AlertCircle,
  Sparkles,
  RefreshCw,
} from 'lucide-react';
import { api } from '../core/api/client';
import Modal from '../components/Modal';

export default function TopicsPage() {
  const [topics, setTopics] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [actionSuccess, setActionSuccess] = useState(null);

  // Filters
  const [statusFilter, setStatusFilter] = useState('');
  const [searchQuery, setSearchQuery] = useState('');

  // Modals
  const [isCreateModalOpen, setIsCreateModalOpen] = useState(false);
  const [isEditModalOpen, setIsEditModalOpen] = useState(false);
  const [selectedTopic, setSelectedTopic] = useState(null);

  // Form State
  const [formData, setFormData] = useState({
    title: '',
    slug: '',
    description: '',
    level: 1,
    order: 0,
    isDemo: false,
  });
  const [formSubmitting, setFormSubmitting] = useState(false);
  const [formError, setFormError] = useState(null);

  // Fetch topics
  async function fetchTopics() {
    try {
      setLoading(true);
      setError(null);
      let url = '/admin/topics?limit=100';
      if (statusFilter) {
        url += `&status=${statusFilter}`;
      }
      const res = await api.get(url);
      setTopics(res?.data?.items || []);
    } catch (err) {
      setError(err.message || 'Không thể tải danh sách chủ đề');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchTopics();
  }, [statusFilter]);

  // Auto generate slug from title
  function handleTitleChange(e) {
    const title = e.target.value;
    const generatedSlug = title
      .toLowerCase()
      .trim()
      .replace(/[àáạảãâầấậẩẫăằắặẳẵ]/g, 'a')
      .replace(/[èéẹẻẽêềếệểễ]/g, 'e')
      .replace(/[ìíịỉĩ]/g, 'i')
      .replace(/[òóọỏõôồốộổỗơờớợởỡ]/g, 'o')
      .replace(/[ùúụủũưừứựửữ]/g, 'u')
      .replace(/[ỳýỵỷỹ]/g, 'y')
      .replace(/đ/g, 'd')
      .replace(/[^a-z0-9 -]/g, '')
      .replace(/\s+/g, '-')
      .replace(/-+/g, '-');

    setFormData((prev) => ({
      ...prev,
      title,
      slug: !selectedTopic ? generatedSlug : prev.slug,
    }));
  }

  // Open Create Modal
  function handleOpenCreate() {
    setSelectedTopic(null);
    setFormData({
      title: '',
      slug: '',
      description: '',
      level: 1,
      order: topics.length + 1,
      isDemo: false,
    });
    setFormError(null);
    setIsCreateModalOpen(true);
  }

  // Open Edit Modal
  function handleOpenEdit(topic) {
    setSelectedTopic(topic);
    setFormData({
      title: topic.title,
      slug: topic.slug,
      description: topic.description || '',
      level: topic.level || 1,
      order: topic.order || 0,
      isDemo: Boolean(topic.isDemo),
    });
    setFormError(null);
    setIsEditModalOpen(true);
  }

  // Submit Create Topic
  async function handleCreateSubmit(e) {
    e.preventDefault();
    if (!formData.title.trim() || !formData.slug.trim()) {
      setFormError('Tiêu đề và slug không được để trống');
      return;
    }

    try {
      setFormSubmitting(true);
      setFormError(null);
      await api.post('/admin/topics', {
        ...formData,
        level: Number(formData.level),
        order: Number(formData.order),
      });

      setIsCreateModalOpen(false);
      setActionSuccess('Tạo chủ đề mới thành công ở trạng thái Nháp (draft)!');
      setTimeout(() => setActionSuccess(null), 4000);
      fetchTopics();
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tạo chủ đề');
    } finally {
      setFormSubmitting(false);
    }
  }

  // Submit Edit Topic
  async function handleEditSubmit(e) {
    e.preventDefault();
    if (!formData.title.trim() || !formData.slug.trim()) {
      setFormError('Tiêu đề và slug không được để trống');
      return;
    }

    try {
      setFormSubmitting(true);
      setFormError(null);
      await api.patch(`/admin/topics/${selectedTopic._id}`, {
        ...formData,
        level: Number(formData.level),
        order: Number(formData.order),
      });

      setIsEditModalOpen(false);
      setActionSuccess('Cập nhật thông tin chủ đề thành công!');
      setTimeout(() => setActionSuccess(null), 4000);
      fetchTopics();
    } catch (err) {
      setFormError(err.message || 'Lỗi khi cập nhật chủ đề');
    } finally {
      setFormSubmitting(false);
    }
  }

  // Publish Topic
  async function handlePublishTopic(topicId) {
    try {
      setError(null);
      await api.post(`/admin/topics/${topicId}/publish`);
      setActionSuccess('Đã công bố chủ đề thành công!');
      setTimeout(() => setActionSuccess(null), 4000);
      fetchTopics();
    } catch (err) {
      setError(err.message || 'Không thể công bố chủ đề');
    }
  }

  // Hide Topic
  async function handleHideTopic(topicId) {
    try {
      setError(null);
      await api.post(`/admin/topics/${topicId}/hide`);
      setActionSuccess('Đã chuyển chủ đề sang trạng thái ẩn!');
      setTimeout(() => setActionSuccess(null), 4000);
      fetchTopics();
    } catch (err) {
      setError(err.message || 'Không thể ẩn chủ đề');
    }
  }

  // Filtered topics by search
  const filteredTopics = topics.filter((t) => {
    if (!searchQuery) return true;
    const q = searchQuery.toLowerCase();
    return (
      t.title.toLowerCase().includes(q) ||
      t.slug.toLowerCase().includes(q) ||
      (t.description && t.description.toLowerCase().includes(q))
    );
  });

  return (
    <div>
      <div className="page-header">
        <div>
          <h1 className="page-title">Quản lý Chủ đề học</h1>
          <p className="page-subtitle">
            Cấu hình chủ đề kiến trúc, cấp độ (Level 1–3) và quản lý xuất bản học liệu.
          </p>
        </div>
        <button onClick={handleOpenCreate} className="btn btn-primary">
          <Plus size={18} />
          <span>Tạo chủ đề mới</span>
        </button>
      </div>

      {actionSuccess && (
        <div className="alert alert-success" style={{ marginBottom: '20px' }}>
          <CheckCircle size={18} />
          <span>{actionSuccess}</span>
        </div>
      )}

      {error && (
        <div className="alert alert-danger" style={{ marginBottom: '20px' }}>
          <AlertCircle size={18} />
          <span>{error}</span>
        </div>
      )}

      {/* Filter and Search Bar */}
      <div className="card" style={{ marginBottom: '20px', padding: '16px' }}>
        <div
          style={{
            display: 'flex',
            flexWrap: 'wrap',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: '16px',
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: '12px', flex: '1', minWidth: '260px' }}>
            <div style={{ position: 'relative', width: '100%', maxWidth: '360px' }}>
              <Search
                size={16}
                style={{
                  position: 'absolute',
                  left: '12px',
                  top: '50%',
                  transform: 'translateY(-50%)',
                  color: 'var(--text-muted)',
                }}
              />
              <input
                type="text"
                placeholder="Tìm theo tên chủ đề, slug..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="form-control"
                style={{ paddingLeft: '36px' }}
              />
            </div>

            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <Filter size={16} color="var(--text-muted)" />
              <select
                value={statusFilter}
                onChange={(e) => setStatusFilter(e.target.value)}
                className="form-control"
                style={{ width: '150px' }}
              >
                <option value="">Tất cả trạng thái</option>
                <option value="draft">Nháp (Draft)</option>
                <option value="published">Đã công bố</option>
                <option value="hidden">Đang ẩn</option>
              </select>
            </div>
          </div>

          <button
            onClick={fetchTopics}
            className="btn btn-secondary btn-sm"
            disabled={loading}
            title="Tải lại danh sách"
          >
            <RefreshCw size={16} className={loading ? 'spin' : ''} />
            <span>Làm mới</span>
          </button>
        </div>
      </div>

      {/* Topics Table */}
      <div className="card">
        {loading && topics.length === 0 ? (
          <div style={{ padding: '48px', textAlign: 'center', color: 'var(--text-muted)' }}>
            <div className="spin" style={{ display: 'inline-block', marginBottom: '8px' }}>
              <RefreshCw size={24} />
            </div>
            <p>Đang tải danh sách chủ đề học...</p>
          </div>
        ) : filteredTopics.length === 0 ? (
          <div style={{ padding: '48px', textAlign: 'center', color: 'var(--text-muted)' }}>
            <BookOpen size={36} style={{ marginBottom: '12px', opacity: 0.4 }} />
            <p style={{ fontWeight: 600, fontSize: '1rem', color: 'var(--text-main)' }}>
              Không tìm thấy chủ đề nào
            </p>
            <p style={{ fontSize: '0.875rem' }}>
              {searchQuery || statusFilter
                ? 'Thử thay đổi bộ lọc hoặc từ khóa tìm kiếm.'
                : 'Chưa có chủ đề học nào trong hệ thống. Hãy tạo chủ đề đầu tiên!'}
            </p>
          </div>
        ) : (
          <div className="table-responsive">
            <table className="table">
              <thead>
                <tr>
                  <th style={{ width: '60px', textAlign: 'center' }}>Thứ tự</th>
                  <th>Tên chủ đề / Slug</th>
                  <th style={{ width: '100px', textAlign: 'center' }}>Cấp độ</th>
                  <th style={{ width: '120px', textAlign: 'center' }}>Trạng thái</th>
                  <th style={{ width: '90px', textAlign: 'center' }}>Demo</th>
                  <th style={{ width: '140px' }}>Ngày tạo</th>
                  <th style={{ width: '180px', textAlign: 'right' }}>Thao tác</th>
                </tr>
              </thead>
              <tbody>
                {filteredTopics.map((topic) => (
                  <tr key={topic._id}>
                    <td style={{ textAlign: 'center', fontWeight: 600, color: 'var(--text-muted)' }}>
                      #{topic.order}
                    </td>
                    <td>
                      <div style={{ fontWeight: 600, color: 'var(--text-main)' }}>
                        {topic.title}
                      </div>
                      <div
                        style={{
                          fontSize: '0.75rem',
                          fontFamily: 'monospace',
                          color: 'var(--text-muted)',
                        }}
                      >
                        {topic.slug}
                      </div>
                      {topic.description && (
                        <div
                          style={{
                            fontSize: '0.8rem',
                            color: 'var(--text-muted)',
                            marginTop: '4px',
                            maxWidth: '360px',
                            whiteSpace: 'nowrap',
                            overflow: 'hidden',
                            textOverflow: 'ellipsis',
                          }}
                        >
                          {topic.description}
                        </div>
                      )}
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      <span className="badge badge-secondary">Level {topic.level || 1}</span>
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      {topic.status === 'published' && (
                        <span className="badge badge-success">Đã công bố</span>
                      )}
                      {topic.status === 'draft' && (
                        <span className="badge badge-warning">Bản nháp</span>
                      )}
                      {topic.status === 'hidden' && (
                        <span className="badge badge-danger">Đang ẩn</span>
                      )}
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      {topic.isDemo ? (
                        <span
                          className="badge"
                          style={{ backgroundColor: '#e0e7ff', color: '#4338ca' }}
                          title="Nội dung thuộc phạm vi Demo B3"
                        >
                          <Sparkles size={12} style={{ marginRight: '4px' }} />
                          Demo
                        </span>
                      ) : (
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.8rem' }}>—</span>
                      )}
                    </td>
                    <td style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                      {new Date(topic.createdAt).toLocaleDateString('vi-VN')}
                    </td>
                    <td style={{ textAlign: 'right' }}>
                      <div style={{ display: 'inline-flex', gap: '6px' }}>
                        <button
                          onClick={() => handleOpenEdit(topic)}
                          className="btn btn-secondary btn-sm"
                          title="Chỉnh sửa thông tin"
                          style={{ padding: '6px 10px' }}
                        >
                          <Edit2 size={14} />
                          <span>Sửa</span>
                        </button>

                        {topic.status !== 'published' ? (
                          <button
                            onClick={() => handlePublishTopic(topic._id)}
                            className="btn btn-primary btn-sm"
                            title="Công bố chủ đề cho sinh viên"
                            style={{ padding: '6px 10px' }}
                          >
                            <CheckCircle size={14} />
                            <span>Công bố</span>
                          </button>
                        ) : (
                          <button
                            onClick={() => handleHideTopic(topic._id)}
                            className="btn btn-secondary btn-sm"
                            title="Tạm ẩn chủ đề"
                            style={{ padding: '6px 10px', color: '#ef4444' }}
                          >
                            <EyeOff size={14} />
                            <span>Ẩn</span>
                          </button>
                        )}
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>

      {/* Modal: Tạo chủ đề mới */}
      <Modal
        isOpen={isCreateModalOpen}
        onClose={() => !formSubmitting && setIsCreateModalOpen(false)}
        title="Tạo chủ đề học mới"
        maxWidth="520px"
      >
        <form onSubmit={handleCreateSubmit}>
          {formError && (
            <div className="alert alert-danger" style={{ marginBottom: '16px' }}>
              <AlertCircle size={16} />
              <span>{formError}</span>
            </div>
          )}

          <div className="form-group">
            <label className="form-label">
              Tên chủ đề <span style={{ color: 'red' }}>*</span>
            </label>
            <input
              type="text"
              required
              placeholder="VD: Introducing Yourself"
              value={formData.title}
              onChange={handleTitleChange}
              className="form-control"
            />
          </div>

          <div className="form-group">
            <label className="form-label">
              Slug nhận diện <span style={{ color: 'red' }}>*</span>
            </label>
            <input
              type="text"
              required
              placeholder="vd: introducing-yourself"
              value={formData.slug}
              onChange={(e) =>
                setFormData({ ...formData, slug: e.target.value.toLowerCase().trim() })
              }
              className="form-control"
            />
            <span style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
              Định danh URL duy nhất, không dấu và viết cách nhau bằng dấu gạch ngang.
            </span>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '16px' }}>
            <div className="form-group">
              <label className="form-label">Cấp độ (Level)</label>
              <select
                value={formData.level}
                onChange={(e) => setFormData({ ...formData, level: e.target.value })}
                className="form-control"
              >
                <option value={1}>Level 1 (Cơ bản)</option>
                <option value={2}>Level 2 (Trung cấp)</option>
                <option value={3}>Level 3 (Nâng cao)</option>
              </select>
            </div>

            <div className="form-group">
              <label className="form-label">Thứ tự hiển thị</label>
              <input
                type="number"
                min="0"
                value={formData.order}
                onChange={(e) => setFormData({ ...formData, order: e.target.value })}
                className="form-control"
              />
            </div>
          </div>

          <div className="form-group">
            <label className="form-label">Mô tả chủ đề</label>
            <textarea
              rows={3}
              placeholder="Mô tả nội dung bài học, bối cảnh giao tiếp kiến trúc..."
              value={formData.description}
              onChange={(e) => setFormData({ ...formData, description: e.target.value })}
              className="form-control"
            />
          </div>

          <div className="form-group" style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            <input
              type="checkbox"
              id="create-isDemo"
              checked={formData.isDemo}
              onChange={(e) => setFormData({ ...formData, isDemo: e.target.checked })}
              style={{ width: '16px', height: '16px', cursor: 'pointer' }}
            />
            <label
              htmlFor="create-isDemo"
              style={{ fontSize: '0.875rem', cursor: 'pointer', userSelect: 'none' }}
            >
              Đánh dấu là nội dung Demo (thuộc danh mục B3: 3 chủ đề demo)
            </label>
          </div>

          <div
            style={{
              display: 'flex',
              justifyContent: 'flex-end',
              gap: '12px',
              marginTop: '24px',
              borderTop: '1px solid var(--border)',
              paddingTop: '16px',
            }}
          >
            <button
              type="button"
              className="btn btn-secondary"
              onClick={() => setIsCreateModalOpen(false)}
              disabled={formSubmitting}
            >
              Hủy
            </button>
            <button type="submit" className="btn btn-primary" disabled={formSubmitting}>
              {formSubmitting ? 'Đang lưu...' : 'Tạo chủ đề (Bản nháp)'}
            </button>
          </div>
        </form>
      </Modal>

      {/* Modal: Chỉnh sửa chủ đề */}
      <Modal
        isOpen={isEditModalOpen}
        onClose={() => !formSubmitting && setIsEditModalOpen(false)}
        title="Chỉnh sửa thông tin chủ đề"
        maxWidth="520px"
      >
        <form onSubmit={handleEditSubmit}>
          {formError && (
            <div className="alert alert-danger" style={{ marginBottom: '16px' }}>
              <AlertCircle size={16} />
              <span>{formError}</span>
            </div>
          )}

          <div className="form-group">
            <label className="form-label">
              Tên chủ đề <span style={{ color: 'red' }}>*</span>
            </label>
            <input
              type="text"
              required
              value={formData.title}
              onChange={(e) => setFormData({ ...formData, title: e.target.value })}
              className="form-control"
            />
          </div>

          <div className="form-group">
            <label className="form-label">
              Slug nhận diện <span style={{ color: 'red' }}>*</span>
            </label>
            <input
              type="text"
              required
              value={formData.slug}
              onChange={(e) =>
                setFormData({ ...formData, slug: e.target.value.toLowerCase().trim() })
              }
              className="form-control"
            />
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '16px' }}>
            <div className="form-group">
              <label className="form-label">Cấp độ (Level)</label>
              <select
                value={formData.level}
                onChange={(e) => setFormData({ ...formData, level: e.target.value })}
                className="form-control"
              >
                <option value={1}>Level 1 (Cơ bản)</option>
                <option value={2}>Level 2 (Trung cấp)</option>
                <option value={3}>Level 3 (Nâng cao)</option>
              </select>
            </div>

            <div className="form-group">
              <label className="form-label">Thứ tự hiển thị</label>
              <input
                type="number"
                min="0"
                value={formData.order}
                onChange={(e) => setFormData({ ...formData, order: e.target.value })}
                className="form-control"
              />
            </div>
          </div>

          <div className="form-group">
            <label className="form-label">Mô tả chủ đề</label>
            <textarea
              rows={3}
              value={formData.description}
              onChange={(e) => setFormData({ ...formData, description: e.target.value })}
              className="form-control"
            />
          </div>

          <div className="form-group" style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            <input
              type="checkbox"
              id="edit-isDemo"
              checked={formData.isDemo}
              onChange={(e) => setFormData({ ...formData, isDemo: e.target.checked })}
              style={{ width: '16px', height: '16px', cursor: 'pointer' }}
            />
            <label
              htmlFor="edit-isDemo"
              style={{ fontSize: '0.875rem', cursor: 'pointer', userSelect: 'none' }}
            >
              Đánh dấu là nội dung Demo (B3)
            </label>
          </div>

          <div
            style={{
              display: 'flex',
              justifyContent: 'flex-end',
              gap: '12px',
              marginTop: '24px',
              borderTop: '1px solid var(--border)',
              paddingTop: '16px',
            }}
          >
            <button
              type="button"
              className="btn btn-secondary"
              onClick={() => setIsEditModalOpen(false)}
              disabled={formSubmitting}
            >
              Hủy
            </button>
            <button type="submit" className="btn btn-primary" disabled={formSubmitting}>
              {formSubmitting ? 'Đang lưu...' : 'Lưu thay đổi'}
            </button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
