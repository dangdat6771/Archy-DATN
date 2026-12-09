import React, { useState, useEffect, useRef } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import {
  BookOpen,
  FileText,
  Plus,
  Search,
  CheckCircle2,
  EyeOff,
  Edit3,
  Trash2,
  AlertCircle,
  RefreshCw,
  Layers,
  ArrowRight,
  Upload,
  Play,
  Pause,
  Volume2,
  Sparkles,
  AlertTriangle,
  X,
  BookMarked,
} from 'lucide-react';
import { api } from '../core/api/client';
import Modal from '../components/Modal';

function normalizeAudioUrl(rawUrl) {
  if (!rawUrl || typeof rawUrl !== 'string') return '';
  const trimmed = rawUrl.trim();
  const r2Match = trimmed.match(/r2\.cloudflarestorage\.com\/(.+)$/);
  if (r2Match) {
    return `/api/v1/uploads/file/${r2Match[1]}`;
  }
  return trimmed;
}

export default function LessonsPage() {
  const navigate = useNavigate();
  const [searchParams, setSearchParams] = useSearchParams();
  const urlTopicId = searchParams.get('topicId') || '';
  const shouldOpenCreate = searchParams.get('create') === '1';

  const [topics, setTopics] = useState([]);
  const [lessons, setLessons] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [actionSuccess, setActionSuccess] = useState(null);

  // Filters
  const [selectedTopicId, setSelectedTopicId] = useState(urlTopicId);
  const [statusFilter, setStatusFilter] = useState('');
  const [searchQuery, setSearchQuery] = useState('');

  // Audio player
  const [playingId, setPlayingId] = useState(null);
  const audioRef = useRef(new Audio());

  // Modals
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingLesson, setEditingLesson] = useState(null);
  const [lessonToDelete, setLessonToDelete] = useState(null);

  // Form state
  const [formData, setFormData] = useState({
    topicId: '',
    title: '',
    titleVi: '',
    description: '',
    learningObjectives: '',
    cefrLevel: 'A1',
    level: 1,
    order: 1,
    audioUrl: '',
    transcriptEn: '',
    transcriptVi: '',
    vocabulary: [],
    status: 'published',
  });
  const [audioUploading, setAudioUploading] = useState(false);
  const [formSubmitting, setFormSubmitting] = useState(false);
  const [deleteSubmitting, setDeleteSubmitting] = useState(false);
  const [formError, setFormError] = useState(null);

  useEffect(() => {
    const a = audioRef.current;
    a.onended = () => setPlayingId(null);
    a.onerror = () => setPlayingId(null);
    return () => {
      a.pause();
      a.src = '';
    };
  }, []);

  function toggleAudio(id, rawUrl) {
    const url = normalizeAudioUrl(rawUrl);
    if (!url) return;
    const a = audioRef.current;
    if (playingId === id) {
      a.pause();
      setPlayingId(null);
    } else {
      a.pause();
      a.src = url;
      a.play()
        .then(() => setPlayingId(id))
        .catch(() => setPlayingId(null));
    }
  }

  async function fetchData() {
    try {
      setLoading(true);
      setError(null);
      const [topicsRes, lessonsRes] = await Promise.all([
        api.get('/admin/topics?limit=100'),
        api.get('/admin/lessons?limit=300'),
      ]);
      const loadedTopics = topicsRes?.data?.items || [];
      const loadedLessons = lessonsRes?.data?.items || [];
      setTopics(loadedTopics);
      setLessons(loadedLessons);

      if (shouldOpenCreate && loadedTopics.length > 0) {
        const defaultTopic = urlTopicId || loadedTopics[0].id;
        const countInTopic = loadedLessons.filter((l) => l.topicId === defaultTopic).length;
        const topicObj = loadedTopics.find((t) => t.id === defaultTopic);
        setEditingLesson(null);
        setFormData({
          topicId: defaultTopic,
          title: '',
          titleVi: '',
          description: '',
          learningObjectives: '',
          cefrLevel: topicObj?.cefrLevel || 'A1',
          level: topicObj?.level || 1,
          order: countInTopic + 1,
          audioUrl: '',
          transcriptEn: '',
          transcriptVi: '',
          vocabulary: [],
          status: 'published',
        });
        setFormError(null);
        setIsModalOpen(true);
        // Remove ?create=1 so reload doesn't re-open
        const nextParams = new URLSearchParams(searchParams);
        nextParams.delete('create');
        setSearchParams(nextParams, { replace: true });
      }
    } catch (err) {
      setError(err.message || 'Không thể tải danh sách bài học');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchData();
  }, []);

  useEffect(() => {
    if (urlTopicId !== selectedTopicId) {
      setSelectedTopicId(urlTopicId);
    }
  }, [urlTopicId]);

  function handleSelectTopicFilter(tId) {
    setSelectedTopicId(tId);
    const next = new URLSearchParams(searchParams);
    if (tId) next.set('topicId', tId);
    else next.delete('topicId');
    setSearchParams(next, { replace: true });
  }

  function handleOpenCreate() {
    const defaultTopicId = selectedTopicId || topics[0]?.id || '';
    const topicObj = topics.find((t) => t.id === defaultTopicId);
    const countInTopic = lessons.filter((l) => l.topicId === defaultTopicId).length;
    setEditingLesson(null);
    setFormData({
      topicId: defaultTopicId,
      title: '',
      titleVi: '',
      description: '',
      learningObjectives: '',
      cefrLevel: topicObj?.cefrLevel || 'A1',
      level: topicObj?.level || 1,
      order: countInTopic + 1,
      audioUrl: '',
      transcriptEn: '',
      transcriptVi: '',
      vocabulary: [],
      status: 'published',
    });
    setFormError(null);
    setIsModalOpen(true);
  }

  function handleOpenEdit(lesson) {
    setEditingLesson(lesson);
    setFormData({
      topicId: lesson.topicId || '',
      title: lesson.title || '',
      titleVi: lesson.titleVi || '',
      description: lesson.description || '',
      learningObjectives: lesson.learningObjectives || '',
      cefrLevel: lesson.cefrLevel || 'A1',
      level: lesson.level || 1,
      order: lesson.order || 1,
      audioUrl: lesson.audioUrl || '',
      transcriptEn: lesson.transcriptEn || '',
      transcriptVi: lesson.transcriptVi || '',
      vocabulary: Array.isArray(lesson.vocabulary) ? lesson.vocabulary : [],
      status: lesson.status || 'draft',
    });
    setFormError(null);
    setIsModalOpen(true);
  }

  function handleCefrChange(cefr) {
    let numericLevel = 1;
    if (cefr === 'A1') numericLevel = 1;
    else if (['A1-A2', 'A2'].includes(cefr)) numericLevel = 2;
    else if (['B1', 'B2'].includes(cefr)) numericLevel = 3;
    setFormData((prev) => ({ ...prev, cefrLevel: cefr, level: numericLevel }));
  }

  async function handleAudioUpload(e) {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!file.type.startsWith('audio/') && !/\.(mp3|wav|m4a|ogg)$/i.test(file.name)) {
      setFormError('Vui lòng chọn file âm thanh (.mp3, .wav, .m4a)');
      return;
    }
    if (file.size > 15 * 1024 * 1024) {
      setFormError('Dung lượng file âm thanh không được vượt quá 15MB');
      return;
    }

    try {
      setAudioUploading(true);
      setFormError(null);
      const uploadData = new FormData();
      uploadData.append('file', file);
      const res = await api.upload('/admin/uploads', uploadData);
      const url = res?.data?.url;
      if (url) {
        setFormData((prev) => ({ ...prev, audioUrl: url }));
        setActionSuccess('Đã tải file âm thanh bài học lên Cloudflare R2!');
        setTimeout(() => setActionSuccess(null), 3000);
      }
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tải âm thanh lên Cloudflare R2');
    } finally {
      setAudioUploading(false);
    }
  }

  function handleAddVocab() {
    setFormData((prev) => ({
      ...prev,
      vocabulary: [...prev.vocabulary, { word: '', phonetic: '', meaningVi: '', example: '' }],
    }));
  }

  function handleVocabChange(index, field, value) {
    setFormData((prev) => {
      const next = [...prev.vocabulary];
      next[index] = { ...next[index], [field]: value };
      return { ...prev, vocabulary: next };
    });
  }

  function handleRemoveVocab(index) {
    setFormData((prev) => ({
      ...prev,
      vocabulary: prev.vocabulary.filter((_, i) => i !== index),
    }));
  }

  async function handleFormSubmit(e) {
    e.preventDefault();
    if (!formData.topicId) {
      setFormError('Vui lòng chọn chủ đề cho bài học');
      return;
    }
    if (!formData.title.trim()) {
      setFormError('Tên bài học tiếng Anh không được để trống');
      return;
    }

    try {
      setFormSubmitting(true);
      setFormError(null);
      const payload = {
        ...formData,
        level: Number(formData.level) || 1,
        order: Number(formData.order) || 1,
      };

      if (editingLesson) {
        await api.patch(`/admin/lessons/${editingLesson.id}`, payload);
        setActionSuccess(`Đã cập nhật bài học "${formData.title}" thành công!`);
      } else {
        await api.post('/admin/lessons', payload);
        setActionSuccess(`Đã tạo bài học "${formData.title}" thành công!`);
      }
      setIsModalOpen(false);
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      setFormError(err.message || 'Lỗi khi lưu bài học');
    } finally {
      setFormSubmitting(false);
    }
  }

  async function handlePublish(lesson) {
    try {
      setError(null);
      await api.post(`/admin/lessons/${lesson.id}/publish`);
      setActionSuccess(`Đã công bố bài học "${lesson.title}"!`);
      setTimeout(() => setActionSuccess(null), 3000);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể công bố bài học');
    }
  }

  async function handleHide(lesson) {
    try {
      setError(null);
      await api.post(`/admin/lessons/${lesson.id}/hide`);
      setActionSuccess(`Đã ẩn bài học "${lesson.title}"!`);
      setTimeout(() => setActionSuccess(null), 3000);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể ẩn bài học');
    }
  }

  async function handleDeleteConfirm() {
    if (!lessonToDelete) return;
    try {
      setDeleteSubmitting(true);
      setError(null);
      await api.delete(`/admin/lessons/${lessonToDelete.id}`);
      setActionSuccess(`Đã xóa bài học "${lessonToDelete.title}"!`);
      setLessonToDelete(null);
      setTimeout(() => setActionSuccess(null), 3500);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể xóa bài học');
      setLessonToDelete(null);
    } finally {
      setDeleteSubmitting(false);
    }
  }

  const filteredLessons = lessons.filter((l) => {
    if (selectedTopicId && l.topicId !== selectedTopicId) return false;
    if (statusFilter && l.status !== statusFilter) return false;
    if (!searchQuery.trim()) return true;
    const q = searchQuery.toLowerCase();
    return (
      (l.title && l.title.toLowerCase().includes(q)) ||
      (l.titleVi && l.titleVi.toLowerCase().includes(q)) ||
      (l.description && l.description.toLowerCase().includes(q)) ||
      (l.transcriptEn && l.transcriptEn.toLowerCase().includes(q))
    );
  });

  function getTopicLabel(topicId) {
    const t = topics.find((item) => item.id === topicId);
    return t ? `${t.title}${t.titleVi ? ` (${t.titleVi})` : ''}` : 'Chủ đề chưa xác định';
  }

  return (
    <div>
      {/* HEADER */}
      <div className="page-header" style={{ marginBottom: '20px' }}>
        <div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '6px' }}>
            <span className="badge badge-sky" style={{ fontSize: '0.75rem', fontWeight: 700 }}>
              Chủ đề → Bài học → Bài luyện tập
            </span>
            <span className="badge badge-violet" style={{ fontSize: '0.75rem', fontWeight: 700 }}>
              {lessons.length} Bài học
            </span>
          </div>
          <h1 className="page-title" style={{ fontSize: '1.65rem' }}>
            <BookMarked size={28} color="var(--primary)" />
            <span>Quản lý Bài học</span>
          </h1>
          <p className="page-subtitle" style={{ fontSize: '0.9rem' }}>
            Mỗi chủ đề gồm nhiều bài học có Audio, Transcript và Từ vựng riêng. Các bài luyện tập sẽ lấy nội dung trực tiếp từ từng bài học này.
          </p>
        </div>

        <button
          onClick={handleOpenCreate}
          className="btn btn-primary"
          disabled={topics.length === 0}
          style={{
            padding: '10px 20px',
            borderRadius: 'var(--radius-lg)',
            boxShadow: 'var(--shadow-md)',
            fontWeight: 700,
          }}
        >
          <Plus size={18} />
          <span>Tạo bài học mới</span>
        </button>
      </div>

      {actionSuccess && (
        <div className="alert alert-success" style={{ marginBottom: '18px' }}>
          <CheckCircle2 size={18} />
          <span>{actionSuccess}</span>
        </div>
      )}
      {error && (
        <div className="alert alert-error" style={{ marginBottom: '18px' }}>
          <AlertCircle size={18} />
          <span>{error}</span>
        </div>
      )}

      {/* CHỌN CHỦ ĐỀ (PILLS) */}
      <div
        className="card"
        style={{
          marginBottom: '16px',
          padding: '10px 14px',
          borderRadius: 'var(--radius-xl)',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: '8px', overflowX: 'auto' }}>
          <button
            onClick={() => handleSelectTopicFilter('')}
            className={`btn btn-sm ${!selectedTopicId ? 'btn-primary' : 'btn-secondary'}`}
            style={{ borderRadius: 'var(--radius-full)', padding: '7px 16px', fontWeight: 700 }}
          >
            <span>Tất cả chủ đề</span>
            <span
              style={{
                marginLeft: '8px',
                background: !selectedTopicId ? 'rgba(255,255,255,0.25)' : 'var(--bg-subtle)',
                padding: '1px 8px',
                borderRadius: '10px',
                fontSize: '0.75rem',
              }}
            >
              {lessons.length}
            </span>
          </button>

          {topics.map((topic) => {
            const count = lessons.filter((l) => l.topicId === topic.id).length;
            const isActive = selectedTopicId === topic.id;
            return (
              <button
                key={topic.id}
                onClick={() => handleSelectTopicFilter(topic.id)}
                className={`btn btn-sm ${isActive ? 'btn-primary' : 'btn-secondary'}`}
                style={{ borderRadius: 'var(--radius-full)', padding: '7px 16px', fontWeight: 700 }}
              >
                <BookOpen size={14} />
                <span>{topic.title}</span>
                <span
                  style={{
                    marginLeft: '4px',
                    background: isActive ? 'rgba(255,255,255,0.25)' : 'var(--bg-subtle)',
                    padding: '1px 8px',
                    borderRadius: '10px',
                    fontSize: '0.75rem',
                  }}
                >
                  {count}
                </span>
              </button>
            );
          })}
        </div>
      </div>

      {/* BỘ LỌC TÌM KIẾM */}
      <div className="card" style={{ marginBottom: '22px', padding: '14px 18px', borderRadius: 'var(--radius-xl)' }}>
        <div className="filter-bar" style={{ margin: 0 }}>
          <div className="filter-group">
            <div className="search-input-wrapper">
              <Search size={18} />
              <input
                type="text"
                placeholder="Tìm tên bài học tiếng Anh, tiếng Việt, nội dung transcript..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="form-control"
              />
            </div>

            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="form-control"
              style={{ width: '170px' }}
            >
              <option value="">Tất cả trạng thái</option>
              <option value="published">Đã công bố</option>
              <option value="draft">Bản nháp</option>
              <option value="hidden">Đang ẩn</option>
            </select>
          </div>

          <button onClick={fetchData} className="btn btn-secondary btn-sm" disabled={loading}>
            <RefreshCw size={15} className={loading ? 'spin' : ''} />
            <span>Làm mới</span>
          </button>
        </div>
      </div>

      {/* DANH SÁCH BÀI HỌC */}
      {loading && lessons.length === 0 ? (
        <div className="card" style={{ padding: '60px', textAlign: 'center', color: 'var(--text-muted)' }}>
          <RefreshCw size={28} className="spin" style={{ display: 'inline-block', marginBottom: '12px', color: 'var(--primary)' }} />
          <p style={{ fontWeight: 600 }}>Đang tải danh sách bài học...</p>
        </div>
      ) : filteredLessons.length === 0 ? (
        <div className="card" style={{ padding: '60px', textAlign: 'center', borderRadius: 'var(--radius-xl)' }}>
          <BookMarked size={48} style={{ marginBottom: '14px', color: 'var(--text-dim)', opacity: 0.6 }} />
          <h3 style={{ fontSize: '1.15rem', fontWeight: 700, marginBottom: '6px' }}>
            Chưa có bài học nào
          </h3>
          <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem', marginBottom: '18px' }}>
            Hãy tạo bài học đầu tiên kèm Audio & Transcript để dùng làm nội dung nguồn cho các bài luyện tập.
          </p>
          <button onClick={handleOpenCreate} className="btn btn-primary" disabled={topics.length === 0}>
            <Plus size={16} />
            <span>Tạo bài học mới</span>
          </button>
        </div>
      ) : (
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(390px, 1fr))', gap: '20px' }}>
          {filteredLessons.map((lesson) => {
            const isPublished = lesson.status === 'published';
            const hasAudio = Boolean(lesson.audioUrl);
            const hasTranscript = Boolean((lesson.transcriptEn || '').trim());
            const isPlaying = playingId === lesson.id;
            const vocabCount = Array.isArray(lesson.vocabulary) ? lesson.vocabulary.length : 0;

            return (
              <div
                key={lesson.id}
                className="card"
                style={{
                  display: 'flex',
                  flexDirection: 'column',
                  borderRadius: '18px',
                  padding: '20px',
                  border: '1px solid var(--border)',
                  boxShadow: 'var(--shadow-sm)',
                }}
              >
                {/* Top badges */}
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '8px', marginBottom: '10px', flexWrap: 'wrap' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '6px', flexWrap: 'wrap' }}>
                    <span className="badge badge-violet" style={{ fontWeight: 800 }}>
                      Bài {String(lesson.order || 1).padStart(2, '0')}
                    </span>
                    <span className="badge badge-sky" style={{ fontWeight: 700 }}>
                      {lesson.cefrLevel || 'A1'}
                    </span>
                    <span
                      style={{
                        fontSize: '0.75rem',
                        fontWeight: 700,
                        color: 'var(--text-muted)',
                        background: 'var(--bg-subtle)',
                        padding: '3px 9px',
                        borderRadius: '99px',
                      }}
                    >
                      {getTopicLabel(lesson.topicId)}
                    </span>
                  </div>

                  {isPublished ? (
                    <span className="badge badge-success" style={{ fontSize: '0.73rem', fontWeight: 700 }}>
                      <CheckCircle2 size={12} style={{ marginRight: '4px' }} />
                      Đã công bố
                    </span>
                  ) : lesson.status === 'draft' ? (
                    <span className="badge badge-warning" style={{ fontSize: '0.73rem', fontWeight: 700 }}>
                      Bản nháp
                    </span>
                  ) : (
                    <span className="badge badge-danger" style={{ fontSize: '0.73rem', fontWeight: 700 }}>
                      Đang ẩn
                    </span>
                  )}
                </div>

                {/* Title */}
                <h3 style={{ fontSize: '1.1rem', fontWeight: 800, color: 'var(--text-main)', margin: '0 0 4px 0' }}>
                  {lesson.title}
                </h3>
                {lesson.titleVi && (
                  <p style={{ fontSize: '0.88rem', fontWeight: 600, color: 'var(--primary)', margin: '0 0 8px 0' }}>
                    {lesson.titleVi}
                  </p>
                )}

                {lesson.description && (
                  <p
                    style={{
                      fontSize: '0.84rem',
                      color: 'var(--text-muted)',
                      lineHeight: 1.5,
                      margin: '0 0 12px 0',
                      display: '-webkit-box',
                      WebkitLineClamp: 2,
                      WebkitBoxOrient: 'vertical',
                      overflow: 'hidden',
                    }}
                  >
                    {lesson.description}
                  </p>
                )}

                {/* Audio & Transcript source preview */}
                <div
                  style={{
                    background: 'var(--bg-subtle)',
                    borderRadius: '12px',
                    padding: '12px',
                    marginBottom: '14px',
                    border: '1px solid var(--border)',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '8px', gap: '8px' }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '6px', fontSize: '0.78rem', fontWeight: 700 }}>
                      <Volume2 size={15} color={hasAudio ? '#0284c7' : '#94a3b8'} />
                      <span style={{ color: hasAudio ? '#0369a1' : 'var(--text-dim)' }}>
                        {hasAudio ? 'Audio bài học sẵn sàng' : 'Chưa có file Audio'}
                      </span>
                    </div>

                    {hasAudio && (
                      <button
                        type="button"
                        onClick={() => toggleAudio(lesson.id, lesson.audioUrl)}
                        className="btn btn-sm btn-secondary"
                        style={{ padding: '4px 10px', fontSize: '0.75rem', borderRadius: '99px' }}
                      >
                        {isPlaying ? <Pause size={13} /> : <Play size={13} />}
                        <span>{isPlaying ? 'Dừng' : 'Nghe thử'}</span>
                      </button>
                    )}
                  </div>

                  {hasTranscript ? (
                    <p
                      style={{
                        fontSize: '0.8rem',
                        color: 'var(--text-main)',
                        margin: 0,
                        lineHeight: 1.45,
                        display: '-webkit-box',
                        WebkitLineClamp: 2,
                        WebkitBoxOrient: 'vertical',
                        overflow: 'hidden',
                        fontStyle: 'italic',
                      }}
                    >
                      “{lesson.transcriptEn}”
                    </p>
                  ) : (
                    <p style={{ fontSize: '0.78rem', color: 'var(--accent-orange)', margin: 0, fontWeight: 600 }}>
                      ⚠ Chưa có Transcript nguồn cho các bài luyện tập
                    </p>
                  )}
                </div>

                {/* Stats */}
                <div style={{ display: 'flex', alignItems: 'center', gap: '10px', marginBottom: '14px', fontSize: '0.8rem', fontWeight: 700, color: 'var(--text-muted)' }}>
                  <span style={{ display: 'inline-flex', alignItems: 'center', gap: '5px' }}>
                    <Layers size={14} color="var(--primary)" />
                    {lesson.exerciseCount ?? 0} bài luyện tập
                  </span>
                  <span>•</span>
                  <span style={{ display: 'inline-flex', alignItems: 'center', gap: '5px' }}>
                    <FileText size={14} color="#0d9488" />
                    {vocabCount} từ vựng
                  </span>
                </div>

                {/* Footer actions */}
                <div style={{ marginTop: 'auto', display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '8px', paddingTop: '12px', borderTop: '1px solid var(--border)' }}>
                  <button
                    onClick={() => navigate(`/practice?topicId=${lesson.topicId}&lessonId=${lesson.id}`)}
                    className="btn btn-sm btn-primary"
                    style={{ borderRadius: '10px', fontWeight: 700 }}
                  >
                    <Layers size={14} />
                    <span>Bài luyện tập ({lesson.exerciseCount ?? 0})</span>
                    <ArrowRight size={14} />
                  </button>

                  <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                    {isPublished ? (
                      <button
                        onClick={() => handleHide(lesson)}
                        className="btn btn-sm btn-secondary"
                        title="Ẩn bài học"
                      >
                        <EyeOff size={15} />
                      </button>
                    ) : (
                      <button
                        onClick={() => handlePublish(lesson)}
                        className="btn btn-sm btn-secondary"
                        title="Công bố bài học"
                        style={{ color: 'var(--success)' }}
                      >
                        <CheckCircle2 size={15} />
                      </button>
                    )}

                    <button
                      onClick={() => handleOpenEdit(lesson)}
                      className="btn btn-sm btn-secondary"
                      title="Chỉnh sửa bài học"
                    >
                      <Edit3 size={15} />
                    </button>

                    <button
                      onClick={() => setLessonToDelete(lesson)}
                      className="btn btn-sm btn-secondary"
                      title="Xóa bài học"
                      style={{ color: 'var(--danger)' }}
                    >
                      <Trash2 size={15} />
                    </button>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* MODAL TẠO / SỬA BÀI HỌC */}
      <Modal
        isOpen={isModalOpen}
        onClose={() => setIsModalOpen(false)}
        title={editingLesson ? `Chỉnh sửa bài học: ${editingLesson.title}` : 'Tạo bài học mới'}
        maxWidth="820px"
      >
        <form onSubmit={handleFormSubmit}>
          {formError && (
            <div className="alert alert-error" style={{ marginBottom: '16px' }}>
              <AlertCircle size={18} />
              <span>{formError}</span>
            </div>
          )}

          <div
            style={{
              background: '#f0f9ff',
              border: '1px solid #bae6fd',
              borderRadius: '12px',
              padding: '11px 14px',
              marginBottom: '18px',
              fontSize: '0.83rem',
              color: '#0369a1',
              display: 'flex',
              alignItems: 'center',
              gap: '8px',
              fontWeight: 600,
            }}
          >
            <Sparkles size={16} />
            <span>
              Nội dung Audio & Transcript bạn nhập tại đây sẽ được dùng làm nguồn chuẩn cho toàn bộ bài luyện tập (Nghe & Nói) thuộc bài học này.
            </span>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '2fr 1fr 1fr', gap: '14px', marginBottom: '14px' }}>
            <div>
              <label className="form-label required">Thuộc Chủ đề</label>
              <select
                value={formData.topicId}
                onChange={(e) => {
                  const tId = e.target.value;
                  const tObj = topics.find((t) => t.id === tId);
                  setFormData((prev) => ({
                    ...prev,
                    topicId: tId,
                    cefrLevel: tObj?.cefrLevel || prev.cefrLevel,
                    level: tObj?.level || prev.level,
                  }));
                }}
                className="form-control"
                required
              >
                <option value="">-- Chọn chủ đề --</option>
                {topics.map((t) => (
                  <option key={t.id} value={t.id}>
                    #{String(t.order || 1).padStart(2, '0')} {t.title} {t.titleVi ? `(${t.titleVi})` : ''}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="form-label">Thứ tự bài</label>
              <input
                type="number"
                min="1"
                value={formData.order}
                onChange={(e) => setFormData((prev) => ({ ...prev, order: e.target.value }))}
                className="form-control"
              />
            </div>

            <div>
              <label className="form-label">Trình độ CEFR</label>
              <select
                value={formData.cefrLevel}
                onChange={(e) => handleCefrChange(e.target.value)}
                className="form-control"
              >
                <option value="A1">A1</option>
                <option value="A1-A2">A1–A2</option>
                <option value="A2">A2</option>
                <option value="B1">B1</option>
              </select>
            </div>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '14px', marginBottom: '14px' }}>
            <div>
              <label className="form-label required">Tên bài học (Tiếng Anh)</label>
              <input
                type="text"
                value={formData.title}
                onChange={(e) => setFormData((prev) => ({ ...prev, title: e.target.value }))}
                placeholder="VD: Dragon Bridge Overview"
                className="form-control"
                required
              />
            </div>
            <div>
              <label className="form-label">Tên bài học (Tiếng Việt)</label>
              <input
                type="text"
                value={formData.titleVi}
                onChange={(e) => setFormData((prev) => ({ ...prev, titleVi: e.target.value }))}
                placeholder="VD: Bài 1: Tổng quan Cầu Rồng"
                className="form-control"
              />
            </div>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '14px', marginBottom: '14px' }}>
            <div>
              <label className="form-label">Mô tả bài học</label>
              <textarea
                rows={2}
                value={formData.description}
                onChange={(e) => setFormData((prev) => ({ ...prev, description: e.target.value }))}
                placeholder="Tóm tắt nội dung trọng tâm của bài học..."
                className="form-control"
              />
            </div>
            <div>
              <label className="form-label">Mục tiêu đầu ra</label>
              <textarea
                rows={2}
                value={formData.learningObjectives}
                onChange={(e) => setFormData((prev) => ({ ...prev, learningObjectives: e.target.value }))}
                placeholder="Sinh viên nghe/nói được nội dung gì sau bài này..."
                className="form-control"
              />
            </div>
          </div>

          {/* AUDIO BÀI HỌC */}
          <div style={{ marginBottom: '14px', padding: '14px', background: 'var(--bg-subtle)', borderRadius: '12px', border: '1px solid var(--border)' }}>
            <label className="form-label" style={{ marginBottom: '8px', display: 'flex', alignItems: 'center', gap: '6px' }}>
              <Volume2 size={16} color="var(--primary)" />
              <span>File Audio gốc của bài học</span>
            </label>
            <div style={{ display: 'flex', gap: '10px', alignItems: 'center', flexWrap: 'wrap' }}>
              <input
                type="text"
                value={formData.audioUrl}
                onChange={(e) => setFormData((prev) => ({ ...prev, audioUrl: e.target.value }))}
                placeholder="/api/v1/uploads/file/audio/... hoặc dán URL âm thanh"
                className="form-control"
                style={{ flex: 1, minWidth: '240px' }}
              />
              <label className="btn btn-secondary btn-sm" style={{ cursor: 'pointer', margin: 0 }}>
                <Upload size={15} />
                <span>{audioUploading ? 'Đang tải...' : 'Tải lên R2'}</span>
                <input
                  type="file"
                  accept="audio/*,.mp3,.wav,.m4a"
                  onChange={handleAudioUpload}
                  style={{ display: 'none' }}
                  disabled={audioUploading}
                />
              </label>
              {formData.audioUrl && (
                <button
                  type="button"
                  onClick={() => toggleAudio('form-preview', formData.audioUrl)}
                  className="btn btn-secondary btn-sm"
                >
                  {playingId === 'form-preview' ? <Pause size={15} /> : <Play size={15} />}
                  <span>{playingId === 'form-preview' ? 'Dừng' : 'Nghe thử'}</span>
                </button>
              )}
            </div>
          </div>

          {/* TRANSCRIPT SONG NGỮ */}
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '14px', marginBottom: '14px' }}>
            <div>
              <label className="form-label">Transcript gốc (Tiếng Anh)</label>
              <textarea
                rows={5}
                value={formData.transcriptEn}
                onChange={(e) => setFormData((prev) => ({ ...prev, transcriptEn: e.target.value }))}
                placeholder="Nhập toàn văn đoạn hội thoại / thuyết minh tiếng Anh của bài học..."
                className="form-control"
              />
            </div>
            <div>
              <label className="form-label">Bản dịch Transcript (Tiếng Việt)</label>
              <textarea
                rows={5}
                value={formData.transcriptVi}
                onChange={(e) => setFormData((prev) => ({ ...prev, transcriptVi: e.target.value }))}
                placeholder="Nhập bản dịch tiếng Việt tương ứng từng câu..."
                className="form-control"
              />
            </div>
          </div>

          {/* TỪ VỰNG TRỌNG TÂM */}
          <div style={{ marginBottom: '16px', padding: '14px', background: 'var(--bg-subtle)', borderRadius: '12px', border: '1px solid var(--border)' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '10px' }}>
              <label className="form-label" style={{ margin: 0 }}>
                Từ vựng trọng tâm ({formData.vocabulary.length})
              </label>
              <button type="button" onClick={handleAddVocab} className="btn btn-secondary btn-sm">
                <Plus size={14} />
                <span>Thêm từ vựng</span>
              </button>
            </div>

            {formData.vocabulary.length === 0 ? (
              <p style={{ fontSize: '0.82rem', color: 'var(--text-muted)', margin: 0 }}>
                Chưa có từ vựng nào. Nhấn "Thêm từ vựng" để bổ sung từ khóa kiến trúc / giao tiếp cho bài học.
              </p>
            ) : (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
                {formData.vocabulary.map((v, idx) => (
                  <div key={idx} style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr 1.3fr 1.5fr auto', gap: '8px', alignItems: 'center' }}>
                    <input
                      type="text"
                      className="form-control"
                      placeholder="Từ vựng EN"
                      value={v.word}
                      onChange={(e) => handleVocabChange(idx, 'word', e.target.value)}
                    />
                    <input
                      type="text"
                      className="form-control"
                      placeholder="/phiên âm/"
                      value={v.phonetic}
                      onChange={(e) => handleVocabChange(idx, 'phonetic', e.target.value)}
                    />
                    <input
                      type="text"
                      className="form-control"
                      placeholder="Nghĩa tiếng Việt"
                      value={v.meaningVi}
                      onChange={(e) => handleVocabChange(idx, 'meaningVi', e.target.value)}
                    />
                    <input
                      type="text"
                      className="form-control"
                      placeholder="Câu ví dụ"
                      value={v.example}
                      onChange={(e) => handleVocabChange(idx, 'example', e.target.value)}
                    />
                    <button
                      type="button"
                      onClick={() => handleRemoveVocab(idx)}
                      className="btn btn-secondary btn-sm"
                      style={{ color: 'var(--danger)', padding: '6px' }}
                    >
                      <X size={14} />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* TRẠNG THÁI + SUBMIT */}
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', paddingTop: '12px', borderTop: '1px solid var(--border)' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
              <label className="form-label" style={{ margin: 0 }}>Trạng thái:</label>
              <select
                value={formData.status}
                onChange={(e) => setFormData((prev) => ({ ...prev, status: e.target.value }))}
                className="form-control"
                style={{ width: '160px' }}
              >
                <option value="draft">Bản nháp</option>
                <option value="published">Công bố ngay</option>
                <option value="hidden">Ẩn tạm thời</option>
              </select>
            </div>

            <div style={{ display: 'flex', gap: '10px' }}>
              <button type="button" onClick={() => setIsModalOpen(false)} className="btn btn-secondary">
                Hủy
              </button>
              <button type="submit" className="btn btn-primary" disabled={formSubmitting}>
                {formSubmitting ? 'Đang lưu...' : editingLesson ? 'Lưu thay đổi' : 'Tạo bài học'}
              </button>
            </div>
          </div>
        </form>
      </Modal>

      {/* MODAL XÓA BÀI HỌC */}
      <Modal
        isOpen={Boolean(lessonToDelete)}
        onClose={() => setLessonToDelete(null)}
        title="Xác nhận xóa bài học"
        maxWidth="460px"
      >
        <div style={{ textAlign: 'center', padding: '8px 0' }}>
          <AlertTriangle size={42} color="var(--danger)" style={{ marginBottom: '12px' }} />
          <p style={{ fontSize: '0.95rem', fontWeight: 700, marginBottom: '8px' }}>
            Bạn có chắc muốn xóa bài học "{lessonToDelete?.title}"?
          </p>
          <p style={{ fontSize: '0.84rem', color: 'var(--text-muted)', marginBottom: '20px' }}>
            Các bài luyện tập đang liên kết với bài học này sẽ không bị xóa mất nhưng sẽ bị gỡ liên kết bài học nguồn.
          </p>
          <div style={{ display: 'flex', justifyContent: 'center', gap: '10px' }}>
            <button onClick={() => setLessonToDelete(null)} className="btn btn-secondary">
              Hủy bỏ
            </button>
            <button
              onClick={handleDeleteConfirm}
              className="btn"
              disabled={deleteSubmitting}
              style={{ background: 'var(--danger)', color: '#fff', fontWeight: 700 }}
            >
              {deleteSubmitting ? 'Đang xóa...' : 'Xóa bài học'}
            </button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
