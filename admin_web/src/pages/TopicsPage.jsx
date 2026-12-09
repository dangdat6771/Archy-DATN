import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  BookOpen,
  Plus,
  Search,
  Filter,
  CheckCircle2,
  EyeOff,
  Edit3,
  Trash2,
  AlertCircle,
  RefreshCw,
  LayoutGrid,
  List,
  Layers,
  ArrowRight,
  Image as ImageIcon,
  Upload,
  Target,
  X,
  AlertTriangle,
  ExternalLink,
} from 'lucide-react';
import { api } from '../core/api/client';
import Modal from '../components/Modal';

export default function TopicsPage() {
  const navigate = useNavigate();
  const [topics, setTopics] = useState([]);
  const [allLessons, setAllLessons] = useState([]);
  const [allExercises, setAllExercises] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [actionSuccess, setActionSuccess] = useState(null);

  // View mode: 'grid' hoặc 'table'
  const [viewMode, setViewMode] = useState('grid');

  // Bộ lọc
  const [searchQuery, setSearchQuery] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [cefrFilter, setCefrFilter] = useState('');

  // Modals
  const [isCreateModalOpen, setIsCreateModalOpen] = useState(false);
  const [isEditModalOpen, setIsEditModalOpen] = useState(false);
  const [isDeleteModalOpen, setIsDeleteModalOpen] = useState(false);
  const [selectedTopic, setSelectedTopic] = useState(null);
  const [topicToDelete, setTopicToDelete] = useState(null);

  // Form State
  const [formData, setFormData] = useState({
    title: '',
    titleVi: '',
    slug: '',
    cefrLevel: 'A1',
    level: 1,
    order: 1,
    imageUrl: '',
    learningObjectives: '',
    description: '',
    status: 'published',
    isDemo: false,
  });

  const [imageUploading, setImageUploading] = useState(false);
  const [formSubmitting, setFormSubmitting] = useState(false);
  const [deleteSubmitting, setDeleteSubmitting] = useState(false);
  const [formError, setFormError] = useState(null);

  // Tải danh sách chủ đề và bài học liên kết
  async function fetchData() {
    try {
      setLoading(true);
      setError(null);
      let url = '/admin/topics?limit=100';
      if (statusFilter) {
        url += `&status=${statusFilter}`;
      }

      const [topicsRes, lessonsRes, exercisesRes] = await Promise.all([
        api.get(url),
        api.get('/admin/lessons?limit=300'),
        api.get('/admin/exercises?limit=300'),
      ]);

      setTopics(topicsRes?.data?.items || []);
      setAllLessons(lessonsRes?.data?.items || []);
      setAllExercises(exercisesRes?.data?.items || []);
    } catch (err) {
      setError(err.message || 'Không thể tải danh sách chủ đề');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchData();
  }, [statusFilter]);

  // Tự sinh slug từ tiêu đề tiếng Anh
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

  // Tự động đồng bộ CEFR sang level
  function handleCefrChange(cefr) {
    let numericLevel = 1;
    if (cefr === 'A1') numericLevel = 1;
    else if (['A1-A2', 'A2'].includes(cefr)) numericLevel = 2;
    else if (['B1', 'B2'].includes(cefr)) numericLevel = 3;

    setFormData((prev) => ({
      ...prev,
      cefrLevel: cefr,
      level: numericLevel,
    }));
  }

  // Tải ảnh đại diện lên Cloudflare R2
  async function handleImageUpload(e) {
    const file = e.target.files?.[0];
    if (!file) return;

    if (!file.type.startsWith('image/')) {
      setFormError('Vui lòng chọn file hình ảnh (PNG, JPG, WEBP)');
      return;
    }

    if (file.size > 5 * 1024 * 1024) {
      setFormError('Dung lượng ảnh đại diện không được vượt quá 5MB');
      return;
    }

    try {
      setImageUploading(true);
      setFormError(null);

      const uploadData = new FormData();
      uploadData.append('file', file);

      const res = await api.upload('/admin/uploads', uploadData);
      const fileInfo = res?.data;

      if (fileInfo?.url) {
        setFormData((prev) => ({ ...prev, imageUrl: fileInfo.url }));
        setActionSuccess('Đã tải ảnh đại diện lên Cloudflare R2 thành công!');
        setTimeout(() => setActionSuccess(null), 3000);
      }
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tải ảnh lên Cloudflare R2');
    } finally {
      setImageUploading(false);
    }
  }

  // Mở modal Tạo chủ đề mới
  function handleOpenCreate() {
    setSelectedTopic(null);
    setFormData({
      title: '',
      titleVi: '',
      slug: '',
      cefrLevel: 'A1',
      level: 1,
      order: topics.length + 1,
      imageUrl: '',
      learningObjectives: '',
      description: '',
      status: 'published',
      isDemo: false,
    });
    setFormError(null);
    setIsCreateModalOpen(true);
  }

  // Mở modal Sửa chủ đề
  function handleOpenEdit(topic) {
    setSelectedTopic(topic);
    setFormData({
      title: topic.title || '',
      titleVi: topic.titleVi || '',
      slug: topic.slug || '',
      cefrLevel: topic.cefrLevel || (topic.level === 2 ? 'A2' : topic.level === 3 ? 'B1' : 'A1'),
      level: topic.level || 1,
      order: topic.order || 0,
      imageUrl: topic.imageUrl || '',
      learningObjectives: topic.learningObjectives || '',
      description: topic.description || '',
      status: topic.status || 'draft',
      isDemo: Boolean(topic.isDemo),
    });
    setFormError(null);
    setIsEditModalOpen(true);
  }

  // Mở modal Xác nhận Xóa chủ đề
  function handleOpenDelete(topic) {
    setTopicToDelete(topic);
    setIsDeleteModalOpen(true);
  }

  // Gửi tạo chủ đề mới
  async function handleCreateSubmit(e) {
    e.preventDefault();
    if (!formData.title.trim() || !formData.slug.trim()) {
      setFormError('Tên tiếng Anh và slug không được để trống');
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
      setActionSuccess(`Đã tạo chủ đề "${formData.title}" thành công!`);
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tạo chủ đề');
    } finally {
      setFormSubmitting(false);
    }
  }

  // Gửi cập nhật chủ đề
  async function handleEditSubmit(e) {
    e.preventDefault();
    if (!formData.title.trim() || !formData.slug.trim()) {
      setFormError('Tên tiếng Anh và slug không được để trống');
      return;
    }

    const topicId = selectedTopic?.id;
    try {
      setFormSubmitting(true);
      setFormError(null);
      await api.patch(`/admin/topics/${topicId}`, {
        ...formData,
        level: Number(formData.level),
        order: Number(formData.order),
      });

      setIsEditModalOpen(false);
      setActionSuccess(`Cập nhật thông tin chủ đề "${formData.title}" thành công!`);
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      setFormError(err.message || 'Lỗi khi cập nhật chủ đề');
    } finally {
      setFormSubmitting(false);
    }
  }

  // Thực hiện Xóa chủ đề
  async function handleDeleteConfirm() {
    if (!topicToDelete) return;

    const topicId = topicToDelete.id;
    try {
      setDeleteSubmitting(true);
      setError(null);
      await api.delete(`/admin/topics/${topicId}?force=true`);
      setIsDeleteModalOpen(false);
      setActionSuccess(`Đã xóa chủ đề "${topicToDelete.title}" thành công!`);
      setTopicToDelete(null);
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể xóa chủ đề');
      setIsDeleteModalOpen(false);
    } finally {
      setDeleteSubmitting(false);
    }
  }

  // Công bố chủ đề
  async function handlePublishTopic(topic) {
    const topicId = topic.id;
    try {
      setError(null);
      await api.post(`/admin/topics/${topicId}/publish`);
      setActionSuccess(`Đã công bố chủ đề "${topic.title}" thành công!`);
      setTimeout(() => setActionSuccess(null), 3000);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể công bố chủ đề');
    }
  }

  // Ẩn chủ đề
  async function handleHideTopic(topic) {
    const topicId = topic.id;
    try {
      setError(null);
      await api.post(`/admin/topics/${topicId}/hide`);
      setActionSuccess(`Đã chuyển chủ đề "${topic.title}" sang trạng thái ẩn!`);
      setTimeout(() => setActionSuccess(null), 3000);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể ẩn chủ đề');
    }
  }

  // Lấy danh sách bài học thuộc chủ đề
  function getTopicLessons(topicId) {
    return allLessons
      .filter((l) => String(l.topicId) === String(topicId))
      .sort((a, b) => (a.order || 0) - (b.order || 0));
  }

  // Đếm số bài luyện tập của chủ đề
  function getExerciseCount(topicId) {
    return allExercises.filter((ex) => {
      const exTopicId = ex.topicId?.id || ex.topicId;
      return String(exTopicId) === String(topicId);
    }).length;
  }

  // Lọc chủ đề
  const filteredTopics = topics.filter((t) => {
    // Lọc theo CEFR
    if (cefrFilter) {
      const topicCefr = t.cefrLevel || (t.level === 2 ? 'A2' : t.level === 3 ? 'B1' : 'A1');
      if (topicCefr !== cefrFilter) return false;
    }

    // Lọc theo trạng thái
    if (statusFilter && t.status !== statusFilter) return false;

    // Tìm kiếm
    if (!searchQuery) return true;
    const q = searchQuery.toLowerCase();
    return (
      (t.title && t.title.toLowerCase().includes(q)) ||
      (t.titleVi && t.titleVi.toLowerCase().includes(q)) ||
      (t.slug && t.slug.toLowerCase().includes(q)) ||
      (t.description && t.description.toLowerCase().includes(q)) ||
      (t.learningObjectives && t.learningObjectives.toLowerCase().includes(q))
    );
  });

  return (
    <div>
      {/* HEADER TRANG TINH TẾ */}
      <div className="page-header" style={{ marginBottom: '20px' }}>
        <div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '6px' }}>
            <span className="badge badge-sky" style={{ fontSize: '0.75rem', fontWeight: 700 }}>
              Architecture ESP Framework
            </span>
            <span className="badge badge-violet" style={{ fontSize: '0.75rem', fontWeight: 700 }}>
              {topics.length} Chủ đề
            </span>
          </div>
          <h1 className="page-title" style={{ fontSize: '1.65rem' }}>
            <BookOpen size={28} color="var(--primary)" />
            <span>Quản lý Chủ đề</span>
          </h1>
          <p className="page-subtitle" style={{ fontSize: '0.9rem' }}>
            Tổ chức và quản lý các chủ đề tiếng Anh giao tiếp chuyên ngành cho sinh viên Kiến trúc.
          </p>
        </div>

        <div>
          <button
            onClick={handleOpenCreate}
            className="btn btn-primary"
            style={{
              padding: '10px 20px',
              borderRadius: 'var(--radius-lg)',
              boxShadow: 'var(--shadow-md)',
              fontWeight: 700,
            }}
          >
            <Plus size={18} />
            <span>Tạo chủ đề mới</span>
          </button>
        </div>
      </div>

      {/* THÔNG BÁO THÀNH CÔNG / LỖI */}
      {actionSuccess && (
        <div className="alert alert-success" style={{ marginBottom: '20px' }}>
          <CheckCircle2 size={18} />
          <span>{actionSuccess}</span>
        </div>
      )}

      {error && (
        <div className="alert alert-error" style={{ marginBottom: '20px' }}>
          <AlertCircle size={18} />
          <span>{error}</span>
        </div>
      )}

      {/* THANH TÌM KIẾM & BỘ LỌC TINH GỌN */}
      <div className="card" style={{ marginBottom: '24px', padding: '14px 18px', borderRadius: 'var(--radius-xl)' }}>
        <div className="filter-bar" style={{ margin: 0 }}>
          <div className="filter-group">
            <div className="search-input-wrapper">
              <Search size={18} />
              <input
                type="text"
                placeholder="Tìm tên chủ đề tiếng Anh, tiếng Việt, slug..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="form-control"
              />
            </div>

            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="form-control"
              style={{ width: '160px' }}
            >
              <option value="">Tất cả trạng thái</option>
              <option value="published">Đã công bố</option>
              <option value="draft">Bản nháp</option>
              <option value="hidden">Đang ẩn</option>
            </select>

            <select
              value={cefrFilter}
              onChange={(e) => setCefrFilter(e.target.value)}
              className="form-control"
              style={{ width: '150px' }}
            >
              <option value="">Tất cả cấp độ</option>
              <option value="A1">A1 (Cơ bản 1)</option>
              <option value="A1-A2">A1–A2 (Cơ bản 1–2)</option>
              <option value="A2">A2 (Cơ bản 2)</option>
              <option value="B1">B1 (Trung cấp)</option>
            </select>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
            <div className="segmented-control">
              <button
                className={`segmented-button ${viewMode === 'grid' ? 'active' : ''}`}
                onClick={() => setViewMode('grid')}
                title="Dạng thẻ lưới"
              >
                <LayoutGrid size={16} />
              </button>
              <button
                className={`segmented-button ${viewMode === 'table' ? 'active' : ''}`}
                onClick={() => setViewMode('table')}
                title="Dạng danh sách"
              >
                <List size={16} />
              </button>
            </div>

            <button
              onClick={fetchData}
              className="btn btn-secondary btn-sm"
              disabled={loading}
              title="Tải lại danh sách"
            >
              <RefreshCw size={15} className={loading ? 'spin' : ''} />
              <span>Làm mới</span>
            </button>
          </div>
        </div>
      </div>

      {/* DANH SÁCH CHỦ ĐỀ */}
      {loading && topics.length === 0 ? (
        <div className="card" style={{ padding: '60px', textAlign: 'center', color: 'var(--text-muted)' }}>
          <RefreshCw size={28} className="spin" style={{ display: 'inline-block', marginBottom: '12px', color: 'var(--primary)' }} />
          <p style={{ fontWeight: 600 }}>Đang tải danh sách chủ đề...</p>
        </div>
      ) : filteredTopics.length === 0 ? (
        <div className="card" style={{ padding: '60px', textAlign: 'center', borderRadius: 'var(--radius-xl)' }}>
          <BookOpen size={48} style={{ marginBottom: '16px', color: 'var(--text-dim)', opacity: 0.6 }} />
          <h3 style={{ fontSize: '1.15rem', fontWeight: 700, color: 'var(--text-main)', marginBottom: '6px' }}>
            Không tìm thấy chủ đề nào
          </h3>
          <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem', marginBottom: '18px' }}>
            {searchQuery || statusFilter || cefrFilter
              ? 'Hãy thử thay đổi điều kiện lọc hoặc từ khóa tìm kiếm.'
              : 'Hiện chưa có chủ đề nào trong hệ thống.'}
          </p>
          <button onClick={handleOpenCreate} className="btn btn-primary">
            <Plus size={16} />
            <span>Tạo chủ đề mới</span>
          </button>
        </div>
      ) : viewMode === 'grid' ? (
        /* DẠNG THẺ LƯỚI HIỆN ĐẠI, MỀM MẠI, BẮT MẮT */
        <div
          style={{
            display: 'grid',
            gridTemplateColumns: 'repeat(auto-fill, minmax(360px, 1fr))',
            gap: '24px',
          }}
        >
          {filteredTopics.map((topic) => {
            const topicId = topic.id;
            const isPublished = topic.status === 'published';
            const topicLessons = getTopicLessons(topicId);
            const lessonCount = topicLessons.length;
            const exerciseCount = getExerciseCount(topicId);

            return (
              <div
                key={topicId}
                className="card"
                style={{
                  display: 'flex',
                  flexDirection: 'column',
                  borderRadius: '20px',
                  overflow: 'hidden',
                  border: '1px solid var(--border)',
                  boxShadow: 'var(--shadow-sm)',
                  transition: 'all 0.25s ease',
                  background: 'var(--bg-card)',
                }}
              >
                {/* ẢNH ĐẠI DIỆN HOẶC BANNER NGHỆ THUẬT */}
                {topic.imageUrl ? (
                  <div
                    style={{
                      height: '160px',
                      width: '100%',
                      position: 'relative',
                      overflow: 'hidden',
                      background: 'var(--bg-card-subtle)',
                    }}
                  >
                    <img
                      src={topic.imageUrl}
                      alt={topic.title}
                      style={{
                        width: '100%',
                        height: '100%',
                        objectFit: 'cover',
                      }}
                      onError={(e) => {
                        e.target.style.display = 'none';
                      }}
                    />
                    <div
                      style={{
                        position: 'absolute',
                        inset: 0,
                        background: 'linear-gradient(to top, rgba(0,0,0,0.6) 0%, transparent 60%)',
                      }}
                    />

                    {/* Số thứ tự đính góc trên bên trái */}
                    <span
                      style={{
                        position: 'absolute',
                        top: '12px',
                        left: '12px',
                        background: 'rgba(0, 0, 0, 0.65)',
                        backdropFilter: 'blur(4px)',
                        color: '#fff',
                        fontSize: '0.75rem',
                        fontWeight: 800,
                        padding: '3px 10px',
                        borderRadius: '12px',
                        letterSpacing: '0.05em',
                      }}
                    >
                      #{String(topic.order || 0).padStart(2, '0')}
                    </span>

                    {/* Badge trạng thái góc trên bên phải */}
                    <div style={{ position: 'absolute', top: '12px', right: '12px' }}>
                      {isPublished ? (
                        <span
                          className="badge"
                          style={{
                            background: 'rgba(16, 185, 129, 0.9)',
                            color: '#fff',
                            backdropFilter: 'blur(4px)',
                            fontSize: '0.725rem',
                            fontWeight: 700,
                          }}
                        >
                          <CheckCircle2 size={12} style={{ marginRight: '4px' }} />
                          Đã công bố
                        </span>
                      ) : topic.status === 'draft' ? (
                        <span
                          className="badge"
                          style={{
                            background: 'rgba(245, 158, 11, 0.9)',
                            color: '#fff',
                            backdropFilter: 'blur(4px)',
                            fontSize: '0.725rem',
                            fontWeight: 700,
                          }}
                        >
                          Bản nháp
                        </span>
                      ) : (
                        <span
                          className="badge"
                          style={{
                            background: 'rgba(239, 68, 68, 0.9)',
                            color: '#fff',
                            backdropFilter: 'blur(4px)',
                            fontSize: '0.725rem',
                            fontWeight: 700,
                          }}
                        >
                          Đang ẩn
                        </span>
                      )}
                    </div>
                  </div>
                ) : (
                  <div
                    style={{
                      height: '110px',
                      background: 'linear-gradient(135deg, #4f46e5 0%, #7c3aed 100%)',
                      position: 'relative',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                    }}
                  >
                    <BookOpen size={44} color="rgba(255, 255, 255, 0.35)" />

                    {/* Số thứ tự đính góc trên bên trái */}
                    <span
                      style={{
                        position: 'absolute',
                        top: '12px',
                        left: '12px',
                        background: 'rgba(0, 0, 0, 0.25)',
                        backdropFilter: 'blur(4px)',
                        color: '#fff',
                        fontSize: '0.75rem',
                        fontWeight: 800,
                        padding: '3px 10px',
                        borderRadius: '12px',
                      }}
                    >
                      #{String(topic.order || 0).padStart(2, '0')}
                    </span>

                    {/* Badge trạng thái */}
                    <div style={{ position: 'absolute', top: '12px', right: '12px' }}>
                      {isPublished ? (
                        <span className="badge badge-published" style={{ fontSize: '0.725rem' }}>
                          <CheckCircle2 size={12} />
                          Đã công bố
                        </span>
                      ) : topic.status === 'draft' ? (
                        <span className="badge badge-draft" style={{ fontSize: '0.725rem' }}>
                          Bản nháp
                        </span>
                      ) : (
                        <span className="badge badge-danger" style={{ fontSize: '0.725rem' }}>
                          Đang ẩn
                        </span>
                      )}
                    </div>
                  </div>
                )}

                {/* THÂN THẺ THÔNG TIN */}
                <div style={{ padding: '20px 22px 22px', flex: 1, display: 'flex', flexDirection: 'column' }}>
                  {/* Hàng phân loại: CEFR */}
                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '12px' }}>
                    <span className="badge badge-sky" style={{ fontSize: '0.75rem', fontWeight: 800 }}>
                      {topic.cefrLevel || (topic.level === 2 ? 'A2' : topic.level === 3 ? 'B1' : 'A1')}
                    </span>

                    {topic.isDemo && (
                      <span className="badge" style={{ backgroundColor: '#e0e7ff', color: '#4338ca', fontSize: '0.725rem' }}>
                        Demo
                      </span>
                    )}
                  </div>

                  {/* Tên chủ đề song ngữ */}
                  <div style={{ marginBottom: '10px' }}>
                    <h3
                      style={{
                        fontSize: '1.25rem',
                        fontWeight: 800,
                        color: 'var(--text-main)',
                        margin: 0,
                        lineHeight: 1.35,
                      }}
                    >
                      {topic.title}
                    </h3>
                    {topic.titleVi && (
                      <div
                        style={{
                          fontSize: '0.95rem',
                          fontWeight: 600,
                          color: 'var(--primary)',
                          marginTop: '3px',
                        }}
                      >
                        {topic.titleVi}
                      </div>
                    )}
                  </div>

                  {/* Slug */}
                  <div style={{ marginBottom: '14px' }}>
                    <code
                      style={{
                        fontSize: '0.725rem',
                        background: 'var(--bg-card-subtle)',
                        padding: '2px 8px',
                        borderRadius: '6px',
                        color: 'var(--text-muted)',
                        border: '1px solid var(--border)',
                      }}
                    >
                      slug: {topic.slug}
                    </code>
                  </div>

                  {/* Mục tiêu học tập */}
                  {topic.learningObjectives ? (
                    <div
                      style={{
                        background: 'var(--bg-card-subtle)',
                        borderRadius: 'var(--radius-lg)',
                        padding: '10px 14px',
                        marginBottom: '14px',
                        borderLeft: '3px solid var(--primary)',
                        fontSize: '0.825rem',
                      }}
                    >
                      <div
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: '6px',
                          fontWeight: 700,
                          color: 'var(--text-main)',
                          marginBottom: '3px',
                        }}
                      >
                        <Target size={14} color="var(--primary)" />
                        <span>Mục tiêu học tập:</span>
                      </div>
                      <div style={{ color: 'var(--text-muted)', lineHeight: 1.45 }}>
                        {topic.learningObjectives}
                      </div>
                    </div>
                  ) : null}

                  {/* Mô tả chủ đề */}
                  <p
                    style={{
                      color: 'var(--text-muted)',
                      fontSize: '0.85rem',
                      lineHeight: 1.5,
                      marginBottom: '14px',
                    }}
                  >
                    {topic.description || 'Chưa có mô tả chi tiết cho chủ đề này.'}
                  </p>

                  {/* Danh sách Bài học thuộc Chủ đề */}
                  <div
                    style={{
                      background: 'var(--bg-subtle)',
                      borderRadius: '14px',
                      padding: '12px',
                      marginBottom: '16px',
                      marginTop: 'auto',
                      border: '1px solid var(--border)',
                    }}
                  >
                    <div
                      style={{
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'space-between',
                        marginBottom: '8px',
                      }}
                    >
                      <span style={{ fontSize: '0.78rem', fontWeight: 800, color: 'var(--text-main)' }}>
                        📚 Bài học trong chủ đề ({lessonCount})
                      </span>
                      <button
                        type="button"
                        onClick={() => navigate(`/lessons?topicId=${topicId}&create=1`)}
                        className="btn btn-sm btn-secondary"
                        style={{ padding: '2px 8px', fontSize: '0.72rem', fontWeight: 700, borderRadius: '8px' }}
                      >
                        <Plus size={12} />
                        <span>Thêm bài</span>
                      </button>
                    </div>

                    {topicLessons.length === 0 ? (
                      <div style={{ fontSize: '0.78rem', color: 'var(--text-muted)', fontStyle: 'italic' }}>
                        Chưa có bài học nào. Thêm bài học để soạn bài luyện tập.
                      </div>
                    ) : (
                      <div style={{ display: 'flex', flexDirection: 'column', gap: '6px' }}>
                        {topicLessons.slice(0, 3).map((l) => (
                          <div
                            key={l.id}
                            onClick={() => navigate(`/practice?topicId=${topicId}&lessonId=${l.id}`)}
                            style={{
                              display: 'flex',
                              alignItems: 'center',
                              justifyContent: 'space-between',
                              gap: '8px',
                              padding: '6px 9px',
                              background: 'var(--bg-card)',
                              borderRadius: '9px',
                              border: '1px solid var(--border)',
                              cursor: 'pointer',
                              fontSize: '0.78rem',
                            }}
                            title="Mở danh sách bài luyện tập của bài học này"
                          >
                            <div style={{ display: 'flex', alignItems: 'center', gap: '6px', minWidth: 0 }}>
                              <span
                                style={{
                                  fontWeight: 800,
                                  color: 'var(--primary)',
                                  fontSize: '0.72rem',
                                  flexShrink: 0,
                                }}
                              >
                                #{String(l.order || 1).padStart(2, '0')}
                              </span>
                              <span
                                style={{
                                  fontWeight: 700,
                                  color: 'var(--text-main)',
                                  whiteSpace: 'nowrap',
                                  overflow: 'hidden',
                                  textOverflow: 'ellipsis',
                                }}
                              >
                                {l.title}
                              </span>
                            </div>
                            <span
                              style={{
                                fontSize: '0.7rem',
                                fontWeight: 700,
                                color: 'var(--text-muted)',
                                flexShrink: 0,
                              }}
                            >
                              {l.exerciseCount ?? 0} BT
                            </span>
                          </div>
                        ))}
                        {topicLessons.length > 3 && (
                          <div style={{ fontSize: '0.74rem', color: 'var(--primary)', fontWeight: 700, paddingLeft: '4px' }}>
                            + {topicLessons.length - 3} bài học khác...
                          </div>
                        )}
                      </div>
                    )}
                  </div>

                  {/* CHÂN CARD: CÁC NÚT THAO TÁC */}
                  <div
                    style={{
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      paddingTop: '14px',
                      borderTop: '1px solid var(--border)',
                      gap: '8px',
                    }}
                  >
                    {/* Quản lý bài học */}
                    <button
                      onClick={() => navigate(`/lessons?topicId=${topicId}`)}
                      className="btn btn-secondary btn-sm"
                      style={{
                        fontSize: '0.8rem',
                        fontWeight: 700,
                        padding: '6px 12px',
                        borderRadius: '8px',
                      }}
                      title="Quản lý bài học thuộc chủ đề này"
                    >
                      <Layers size={14} color="var(--primary)" />
                      <span>Bài học ({lessonCount}) · {exerciseCount} BT</span>
                    </button>

                    <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                      {/* Sửa */}
                      <button
                        onClick={() => handleOpenEdit(topic)}
                        className="btn btn-secondary btn-sm"
                        style={{ padding: '6px 10px', borderRadius: '8px' }}
                        title="Chỉnh sửa chủ đề"
                      >
                        <Edit3 size={15} />
                      </button>

                      {/* Công bố / Ẩn */}
                      {isPublished ? (
                        <button
                          onClick={() => handleHideTopic(topic)}
                          className="btn btn-secondary btn-sm"
                          style={{ padding: '6px 10px', borderRadius: '8px', color: 'var(--text-muted)' }}
                          title="Ẩn chủ đề"
                        >
                          <EyeOff size={15} />
                        </button>
                      ) : (
                        <button
                          onClick={() => handlePublishTopic(topic)}
                          className="btn btn-secondary btn-sm text-success"
                          style={{ padding: '6px 10px', borderRadius: '8px' }}
                          title="Công bố chủ đề"
                        >
                          <CheckCircle2 size={15} />
                        </button>
                      )}

                      {/* XÓA CHỦ ĐỀ */}
                      <button
                        onClick={() => handleOpenDelete(topic)}
                        className="btn btn-secondary btn-sm text-danger"
                        style={{
                          padding: '6px 10px',
                          borderRadius: '8px',
                          borderColor: '#fecaca',
                          background: '#fef2f2',
                        }}
                        title="Xóa chủ đề này"
                      >
                        <Trash2 size={15} />
                      </button>
                    </div>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      ) : (
        /* DẠNG BẢNG DANH SÁCH (TABLE) */
        <div className="card table-container" style={{ borderRadius: '20px' }}>
          <table className="table">
            <thead>
              <tr>
                <th style={{ width: '60px' }}>STT</th>
                <th>Tên chủ đề (Song ngữ)</th>
                <th>Cấp độ</th>
                <th>Số bài học</th>
                <th>Trạng thái</th>
                <th style={{ textAlign: 'right' }}>Thao tác</th>
              </tr>
            </thead>
            <tbody>
              {filteredTopics.map((topic) => {
                const topicId = topic.id;
                const isPublished = topic.status === 'published';
                const lessonCount = getTopicLessons(topicId).length;
                const exerciseCount = getExerciseCount(topicId);

                return (
                  <tr key={topicId}>
                    <td style={{ fontWeight: 800, color: 'var(--text-dim)' }}>
                      #{String(topic.order || 0).padStart(2, '0')}
                    </td>
                    <td>
                      <div style={{ fontWeight: 800, color: 'var(--text-main)', fontSize: '0.95rem' }}>
                        {topic.title}
                      </div>
                      {topic.titleVi && (
                        <div style={{ fontSize: '0.85rem', color: 'var(--primary)', fontWeight: 600 }}>
                          {topic.titleVi}
                        </div>
                      )}
                      <div style={{ fontSize: '0.725rem', color: 'var(--text-muted)' }}>slug: {topic.slug}</div>
                    </td>
                    <td>
                      <span className="badge badge-sky" style={{ fontWeight: 700 }}>
                        {topic.cefrLevel || (topic.level === 2 ? 'A2' : topic.level === 3 ? 'B1' : 'A1')}
                      </span>
                    </td>
                    <td>
                      <button
                        onClick={() => navigate(`/lessons?topicId=${topicId}`)}
                        className="btn btn-secondary btn-sm"
                        style={{ fontSize: '0.8rem', padding: '4px 10px' }}
                      >
                        <Layers size={13} />
                        <span>{lessonCount} bài học · {exerciseCount} BT</span>
                      </button>
                    </td>
                    <td>
                      {isPublished ? (
                        <span className="badge badge-published">
                          <CheckCircle2 size={12} />
                          Đã công bố
                        </span>
                      ) : topic.status === 'draft' ? (
                        <span className="badge badge-draft">Bản nháp</span>
                      ) : (
                        <span className="badge badge-danger">Đang ẩn</span>
                      )}
                    </td>
                    <td>
                      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '6px' }}>
                        <button
                          onClick={() => handleOpenEdit(topic)}
                          className="btn btn-secondary btn-sm"
                          title="Chỉnh sửa"
                        >
                          <Edit3 size={14} />
                        </button>
                        {isPublished ? (
                          <button
                            onClick={() => handleHideTopic(topic)}
                            className="btn btn-secondary btn-sm"
                            title="Ẩn chủ đề"
                          >
                            <EyeOff size={14} />
                          </button>
                        ) : (
                          <button
                            onClick={() => handlePublishTopic(topic)}
                            className="btn btn-primary btn-sm"
                            title="Công bố"
                          >
                            <CheckCircle2 size={14} />
                          </button>
                        )}
                        <button
                          onClick={() => handleOpenDelete(topic)}
                          className="btn btn-secondary btn-sm text-danger"
                          style={{ borderColor: '#fecaca', background: '#fef2f2' }}
                          title="Xóa chủ đề"
                        >
                          <Trash2 size={14} />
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

      {/* MODAL XÁC NHẬN XÓA CHỦ ĐỀ */}
      {isDeleteModalOpen && topicToDelete && (
        <Modal
          isOpen={isDeleteModalOpen}
          onClose={() => {
            setIsDeleteModalOpen(false);
            setTopicToDelete(null);
          }}
          title="Xác nhận xóa chủ đề"
          maxWidth="500px"
        >
          <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
            <div
              style={{
                display: 'flex',
                alignItems: 'center',
                gap: '12px',
                padding: '16px',
                background: '#fef2f2',
                borderRadius: 'var(--radius-lg)',
                border: '1px solid #fecaca',
              }}
            >
              <div
                style={{
                  width: '42px',
                  height: '42px',
                  borderRadius: '50%',
                  background: '#fee2e2',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  flexShrink: 0,
                }}
              >
                <AlertTriangle size={24} color="#dc2626" />
              </div>
              <div>
                <h4 style={{ margin: 0, fontSize: '1rem', fontWeight: 700, color: '#991b1b' }}>
                  Bạn có chắc muốn xóa chủ đề này?
                </h4>
                <p style={{ margin: '4px 0 0', fontSize: '0.85rem', color: '#b91c1c' }}>
                  Hành động này không thể hoàn tác sau khi thực hiện.
                </p>
              </div>
            </div>

            <div
              style={{
                background: 'var(--bg-card-subtle)',
                padding: '14px 16px',
                borderRadius: 'var(--radius-md)',
                border: '1px solid var(--border)',
              }}
            >
              <div style={{ fontSize: '0.8rem', color: 'var(--text-dim)', fontWeight: 600 }}>Chủ đề sẽ bị xóa:</div>
              <div style={{ fontSize: '1.05rem', fontWeight: 800, color: 'var(--text-main)', marginTop: '2px' }}>
                {topicToDelete.title}
              </div>
              {topicToDelete.titleVi && (
                <div style={{ fontSize: '0.9rem', color: 'var(--primary)', fontWeight: 600 }}>
                  {topicToDelete.titleVi}
                </div>
              )}

              {getExerciseCount(topicToDelete.id) > 0 && (
                <div style={{ marginTop: '10px', fontSize: '0.825rem', color: '#dc2626', fontWeight: 600 }}>
                  ⚠️ Chủ đề này đang có {getExerciseCount(topicToDelete.id)} bài học liên kết. Tất cả các bài học đó cũng sẽ bị xóa vĩnh viễn!
                </div>
              )}
            </div>

            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '12px', marginTop: '8px' }}>
              <button
                type="button"
                onClick={() => {
                  setIsDeleteModalOpen(false);
                  setTopicToDelete(null);
                }}
                className="btn btn-secondary"
                disabled={deleteSubmitting}
              >
                Hủy bỏ
              </button>
              <button
                type="button"
                onClick={handleDeleteConfirm}
                className="btn btn-danger"
                disabled={deleteSubmitting}
                style={{
                  background: '#dc2626',
                  borderColor: '#dc2626',
                  color: '#fff',
                }}
              >
                {deleteSubmitting ? <RefreshCw size={15} className="spin" /> : <Trash2 size={15} />}
                <span>Xác nhận xóa</span>
              </button>
            </div>
          </div>
        </Modal>
      )}

      {/* MODAL TẠO CHỦ ĐỀ MỚI */}
      {isCreateModalOpen && (
        <Modal
          isOpen={isCreateModalOpen}
          onClose={() => setIsCreateModalOpen(false)}
          title="Tạo chủ đề học mới"
          maxWidth="680px"
        >
          <form onSubmit={handleCreateSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '18px' }}>
            {formError && (
              <div className="alert alert-error">
                <AlertCircle size={16} />
                <span>{formError}</span>
              </div>
            )}

            {/* Tên tiếng Anh & Tên tiếng Việt */}
            <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr', gap: '16px' }}>
              <div>
                <label className="form-label required">Tên chủ đề tiếng Anh</label>
                <input
                  type="text"
                  placeholder="VD: Introducing Yourself"
                  value={formData.title}
                  onChange={handleTitleChange}
                  className="form-control"
                  required
                />
              </div>

              <div>
                <label className="form-label">Tên chủ đề tiếng Việt</label>
                <input
                  type="text"
                  placeholder="VD: Giới thiệu bản thân"
                  value={formData.titleVi}
                  onChange={(e) => setFormData((prev) => ({ ...prev, titleVi: e.target.value }))}
                  className="form-control"
                />
              </div>
            </div>

            {/* Slug định danh */}
            <div>
              <label className="form-label required">Slug định danh (URL-friendly)</label>
              <input
                type="text"
                placeholder="introducing-yourself"
                value={formData.slug}
                onChange={(e) => setFormData((prev) => ({ ...prev, slug: e.target.value }))}
                className="form-control"
                required
              />
            </div>

            {/* Cấp độ CEFR & Thứ tự */}
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '14px' }}>
              <div>
                <label className="form-label required">Cấp độ (CEFR)</label>
                <select
                  value={formData.cefrLevel}
                  onChange={(e) => handleCefrChange(e.target.value)}
                  className="form-control"
                >
                  <option value="A1">A1 (Cơ bản 1)</option>
                  <option value="A1-A2">A1–A2 (Cơ bản 1–2)</option>
                  <option value="A2">A2 (Cơ bản 2)</option>
                  <option value="B1">B1 (Trung cấp)</option>
                </select>
              </div>

              <div>
                <label className="form-label">Thứ tự (#)</label>
                <input
                  type="number"
                  value={formData.order}
                  onChange={(e) => setFormData((prev) => ({ ...prev, order: e.target.value }))}
                  className="form-control"
                />
              </div>
            </div>

            {/* Ảnh đại diện Cloudflare R2 */}
            <div>
              <label className="form-label">Ảnh đại diện chủ đề</label>
              <div style={{ display: 'flex', gap: '12px', alignItems: 'center' }}>
                <div style={{ flex: 1 }}>
                  <input
                    type="text"
                    placeholder="https://... hoặc tải ảnh lên bên cạnh"
                    value={formData.imageUrl}
                    onChange={(e) => setFormData((prev) => ({ ...prev, imageUrl: e.target.value }))}
                    className="form-control"
                  />
                </div>
                <label
                  className="btn btn-secondary"
                  style={{
                    cursor: imageUploading ? 'not-allowed' : 'pointer',
                    margin: 0,
                    whiteSpace: 'nowrap',
                  }}
                >
                  {imageUploading ? <RefreshCw size={15} className="spin" /> : <Upload size={15} />}
                  <span>{imageUploading ? 'Đang tải...' : 'Upload R2'}</span>
                  <input
                    type="file"
                    accept="image/*"
                    onChange={handleImageUpload}
                    disabled={imageUploading}
                    style={{ display: 'none' }}
                  />
                </label>
              </div>
              {formData.imageUrl && (
                <div style={{ marginTop: '8px', display: 'flex', alignItems: 'center', gap: '10px' }}>
                  <img
                    src={formData.imageUrl}
                    alt="Preview"
                    style={{ width: '60px', height: '40px', objectFit: 'cover', borderRadius: '6px', border: '1px solid var(--border)' }}
                  />
                  <span style={{ fontSize: '0.75rem', color: 'var(--accent-emerald)', fontWeight: 600 }}>
                    ✓ Đã chọn ảnh đại diện
                  </span>
                  <button
                    type="button"
                    onClick={() => setFormData((prev) => ({ ...prev, imageUrl: '' }))}
                    className="btn btn-link btn-sm text-danger"
                    style={{ padding: 0, fontSize: '0.75rem' }}
                  >
                    Xóa ảnh
                  </button>
                </div>
              )}
            </div>

            {/* Mục tiêu học tập */}
            <div>
              <label className="form-label">Mục tiêu học tập (Learning Objectives)</label>
              <textarea
                rows={2}
                placeholder="VD: Sinh viên có thể tự giới thiệu tên, tuổi, quê quán, ngành học và chào hỏi làm quen bằng tiếng Anh."
                value={formData.learningObjectives}
                onChange={(e) => setFormData((prev) => ({ ...prev, learningObjectives: e.target.value }))}
                className="form-control"
              />
            </div>

            {/* Mô tả chi tiết */}
            <div>
              <label className="form-label">Mô tả chủ đề</label>
              <textarea
                rows={3}
                placeholder="VD: Giúp sinh viên nắm vững cấu trúc giao tiếp cơ bản, từ vựng và tự tin tương tác trong môi trường đại học."
                value={formData.description}
                onChange={(e) => setFormData((prev) => ({ ...prev, description: e.target.value }))}
                className="form-control"
              />
            </div>

            {/* Trạng thái & Demo */}
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', paddingTop: '8px', borderTop: '1px solid var(--border)' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
                <input
                  type="checkbox"
                  id="createIsDemo"
                  checked={formData.isDemo}
                  onChange={(e) => setFormData((prev) => ({ ...prev, isDemo: e.target.checked }))}
                  style={{ width: '18px', height: '18px', cursor: 'pointer' }}
                />
                <label htmlFor="createIsDemo" style={{ fontSize: '0.85rem', fontWeight: 600, cursor: 'pointer' }}>
                  Gói bài mẫu Demo
                </label>
              </div>

              <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <label style={{ fontSize: '0.85rem', fontWeight: 600 }}>Trạng thái:</label>
                <select
                  value={formData.status}
                  onChange={(e) => setFormData((prev) => ({ ...prev, status: e.target.value }))}
                  className="form-control"
                  style={{ width: '130px' }}
                >
                  <option value="draft">Bản nháp</option>
                  <option value="published">Đã xuất bản</option>
                  <option value="hidden">Ẩn</option>
                </select>
              </div>
            </div>

            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '12px', marginTop: '12px' }}>
              <button
                type="button"
                onClick={() => setIsCreateModalOpen(false)}
                className="btn btn-secondary"
                disabled={formSubmitting}
              >
                Hủy
              </button>
              <button type="submit" className="btn btn-primary" disabled={formSubmitting}>
                {formSubmitting ? <RefreshCw size={16} className="spin" /> : <Plus size={16} />}
                <span>Lưu chủ đề</span>
              </button>
            </div>
          </form>
        </Modal>
      )}

      {/* MODAL SỬA CHỦ ĐỀ */}
      {isEditModalOpen && (
        <Modal
          isOpen={isEditModalOpen}
          onClose={() => setIsEditModalOpen(false)}
          title={`Chỉnh sửa chủ đề: ${selectedTopic?.title}`}
          maxWidth="680px"
        >
          <form onSubmit={handleEditSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '18px' }}>
            {formError && (
              <div className="alert alert-error">
                <AlertCircle size={16} />
                <span>{formError}</span>
              </div>
            )}

            {/* Tên tiếng Anh & Tên tiếng Việt */}
            <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr', gap: '16px' }}>
              <div>
                <label className="form-label required">Tên chủ đề tiếng Anh</label>
                <input
                  type="text"
                  value={formData.title}
                  onChange={(e) => setFormData((prev) => ({ ...prev, title: e.target.value }))}
                  className="form-control"
                  required
                />
              </div>

              <div>
                <label className="form-label">Tên chủ đề tiếng Việt</label>
                <input
                  type="text"
                  value={formData.titleVi}
                  onChange={(e) => setFormData((prev) => ({ ...prev, titleVi: e.target.value }))}
                  className="form-control"
                />
              </div>
            </div>

            {/* Slug */}
            <div>
              <label className="form-label required">Slug định danh</label>
              <input
                type="text"
                value={formData.slug}
                onChange={(e) => setFormData((prev) => ({ ...prev, slug: e.target.value }))}
                className="form-control"
                required
              />
            </div>

            {/* Cấp độ CEFR & Thứ tự */}
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '14px' }}>
              <div>
                <label className="form-label required">Cấp độ (CEFR)</label>
                <select
                  value={formData.cefrLevel}
                  onChange={(e) => handleCefrChange(e.target.value)}
                  className="form-control"
                >
                  <option value="A1">A1 (Cơ bản 1)</option>
                  <option value="A1-A2">A1–A2 (Cơ bản 1–2)</option>
                  <option value="A2">A2 (Cơ bản 2)</option>
                  <option value="B1">B1 (Trung cấp)</option>
                </select>
              </div>

              <div>
                <label className="form-label">Thứ tự (#)</label>
                <input
                  type="number"
                  value={formData.order}
                  onChange={(e) => setFormData((prev) => ({ ...prev, order: e.target.value }))}
                  className="form-control"
                />
              </div>
            </div>

            {/* Ảnh đại diện Cloudflare R2 */}
            <div>
              <label className="form-label">Ảnh đại diện chủ đề</label>
              <div style={{ display: 'flex', gap: '12px', alignItems: 'center' }}>
                <div style={{ flex: 1 }}>
                  <input
                    type="text"
                    placeholder="https://... hoặc tải ảnh lên bên cạnh"
                    value={formData.imageUrl}
                    onChange={(e) => setFormData((prev) => ({ ...prev, imageUrl: e.target.value }))}
                    className="form-control"
                  />
                </div>
                <label
                  className="btn btn-secondary"
                  style={{
                    cursor: imageUploading ? 'not-allowed' : 'pointer',
                    margin: 0,
                    whiteSpace: 'nowrap',
                  }}
                >
                  {imageUploading ? <RefreshCw size={15} className="spin" /> : <Upload size={15} />}
                  <span>{imageUploading ? 'Đang tải...' : 'Upload R2'}</span>
                  <input
                    type="file"
                    accept="image/*"
                    onChange={handleImageUpload}
                    disabled={imageUploading}
                    style={{ display: 'none' }}
                  />
                </label>
              </div>
              {formData.imageUrl && (
                <div style={{ marginTop: '8px', display: 'flex', alignItems: 'center', gap: '10px' }}>
                  <img
                    src={formData.imageUrl}
                    alt="Preview"
                    style={{ width: '60px', height: '40px', objectFit: 'cover', borderRadius: '6px', border: '1px solid var(--border)' }}
                  />
                  <span style={{ fontSize: '0.75rem', color: 'var(--accent-emerald)', fontWeight: 600 }}>
                    ✓ Đã chọn ảnh đại diện
                  </span>
                  <button
                    type="button"
                    onClick={() => setFormData((prev) => ({ ...prev, imageUrl: '' }))}
                    className="btn btn-link btn-sm text-danger"
                    style={{ padding: 0, fontSize: '0.75rem' }}
                  >
                    Xóa ảnh
                  </button>
                </div>
              )}
            </div>

            {/* Mục tiêu học tập */}
            <div>
              <label className="form-label">Mục tiêu học tập</label>
              <textarea
                rows={2}
                value={formData.learningObjectives}
                onChange={(e) => setFormData((prev) => ({ ...prev, learningObjectives: e.target.value }))}
                className="form-control"
              />
            </div>

            {/* Mô tả chi tiết */}
            <div>
              <label className="form-label">Mô tả chủ đề</label>
              <textarea
                rows={3}
                value={formData.description}
                onChange={(e) => setFormData((prev) => ({ ...prev, description: e.target.value }))}
                className="form-control"
              />
            </div>

            {/* Trạng thái & Demo */}
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', paddingTop: '8px', borderTop: '1px solid var(--border)' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
                <input
                  type="checkbox"
                  id="editIsDemo"
                  checked={formData.isDemo}
                  onChange={(e) => setFormData((prev) => ({ ...prev, isDemo: e.target.checked }))}
                  style={{ width: '18px', height: '18px', cursor: 'pointer' }}
                />
                <label htmlFor="editIsDemo" style={{ fontSize: '0.85rem', fontWeight: 600, cursor: 'pointer' }}>
                  Gói bài mẫu Demo
                </label>
              </div>

              <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <label style={{ fontSize: '0.85rem', fontWeight: 600 }}>Trạng thái:</label>
                <select
                  value={formData.status}
                  onChange={(e) => setFormData((prev) => ({ ...prev, status: e.target.value }))}
                  className="form-control"
                  style={{ width: '130px' }}
                >
                  <option value="draft">Bản nháp</option>
                  <option value="published">Đã xuất bản</option>
                  <option value="hidden">Ẩn</option>
                </select>
              </div>
            </div>

            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '12px', marginTop: '12px' }}>
              <button
                type="button"
                onClick={() => setIsEditModalOpen(false)}
                className="btn btn-secondary"
                disabled={formSubmitting}
              >
                Hủy
              </button>
              <button type="submit" className="btn btn-primary" disabled={formSubmitting}>
                {formSubmitting ? <RefreshCw size={16} className="spin" /> : <Edit3 size={16} />}
                <span>Lưu thay đổi</span>
              </button>
            </div>
          </form>
        </Modal>
      )}
    </div>
  );
}
