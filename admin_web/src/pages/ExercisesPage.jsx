import React, { useState, useEffect, useRef } from 'react';
import {
  FileCheck2,
  Plus,
  Filter,
  CheckCircle,
  EyeOff,
  AlertCircle,
  Sparkles,
  RefreshCw,
  UploadCloud,
  Headphones,
  Mic,
  Music,
  Trash2,
  Eye,
  Play,
  Pause,
} from 'lucide-react';
import { api } from '../core/api/client';
import Modal from '../components/Modal';

export default function ExercisesPage() {
  const [exercises, setExercises] = useState([]);
  const [topics, setTopics] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [actionSuccess, setActionSuccess] = useState(null);

  // Filters
  const [topicFilter, setTopicFilter] = useState('');
  const [typeFilter, setTypeFilter] = useState('');
  const [statusFilter, setStatusFilter] = useState('');

  // Modals
  const [isCreateModalOpen, setIsCreateModalOpen] = useState(false);
  const [selectedExercise, setSelectedExercise] = useState(null);
  const [isDetailModalOpen, setIsDetailModalOpen] = useState(false);

  // Form State for creating exercise
  const [formData, setFormData] = useState({
    topicId: '',
    title: '',
    type: 'listening_mcq',
    instructions: '',
    level: 1,
    order: 0,
    audioAssetId: null,
    isDemo: false,
    questions: [
      {
        prompt: '',
        options: ['', '', '', ''],
        correctAnswers: [''],
        explanation: '',
      },
    ],
    speaking: {
      targetText: '',
      maxSeconds: 30,
      contextVietnamese: '',
    },
  });

  // Audio Upload & Preview State
  const [audioUploading, setAudioUploading] = useState(false);
  const [uploadedAudioInfo, setUploadedAudioInfo] = useState(null);
  const [isPlayingAudio, setIsPlayingAudio] = useState(false);
  const audioPreviewRef = useRef(new Audio());

  useEffect(() => {
    const a = audioPreviewRef.current;
    a.onended = () => setIsPlayingAudio(false);
    a.onerror = () => setIsPlayingAudio(false);
    return () => {
      a.pause();
      a.src = '';
    };
  }, []);

  function togglePreviewAudio(url) {
    if (!url) return;
    const a = audioPreviewRef.current;
    if (isPlayingAudio) {
      a.pause();
      setIsPlayingAudio(false);
    } else {
      a.pause();
      a.src = url;
      a.play().then(() => setIsPlayingAudio(true)).catch((err) => {
        console.warn('Audio preview error:', err);
        setIsPlayingAudio(false);
      });
    }
  }

  const [formSubmitting, setFormSubmitting] = useState(false);
  const [formError, setFormError] = useState(null);

  // Fetch topics and exercises
  async function fetchData() {
    try {
      setLoading(true);
      setError(null);

      const [topicsRes, exercisesRes] = await Promise.all([
        api.get('/admin/topics?limit=100'),
        api.get(
          `/admin/exercises?limit=100${topicFilter ? `&topicId=${topicFilter}` : ''}${typeFilter ? `&type=${typeFilter}` : ''
          }${statusFilter ? `&status=${statusFilter}` : ''}`
        ),
      ]);

      const loadedTopics = topicsRes?.data?.items || [];
      setTopics(loadedTopics);
      setExercises(exercisesRes?.data?.items || []);
    } catch (err) {
      setError(err.message || 'Không thể tải dữ liệu bài tập');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchData();
  }, [topicFilter, typeFilter, statusFilter]);

  // Open Create Modal
  function handleOpenCreate() {
    const defaultTopicId = topicFilter || (topics.length > 0 ? topics[0]._id : '');
    setFormData({
      topicId: defaultTopicId,
      title: '',
      type: 'listening_mcq',
      instructions: '',
      level: 1,
      order: exercises.length + 1,
      audioAssetId: null,
      isDemo: false,
      questions: [
        {
          prompt: '',
          options: ['', '', '', ''],
          correctAnswers: [''],
          explanation: '',
        },
      ],
      speaking: {
        targetText: '',
        maxSeconds: 30,
        contextVietnamese: '',
      },
    });
    setUploadedAudioInfo(null);
    setFormError(null);
    setIsCreateModalOpen(true);
  }

  // Handle Audio File Upload
  async function handleAudioUpload(e) {
    const file = e.target.files?.[0];
    if (!file) return;

    if (!file.name.toLowerCase().endsWith('.mp3') && file.type !== 'audio/mpeg') {
      setFormError('Chỉ chấp nhận file âm thanh định dạng .mp3');
      return;
    }

    if (file.size > 5 * 1024 * 1024) {
      setFormError('Dung lượng file audio không được vượt quá 5MB');
      return;
    }

    try {
      setAudioUploading(true);
      setFormError(null);

      const uploadData = new FormData();
      uploadData.append('file', file);
      uploadData.append('title', file.name);

      const res = await api.upload('/admin/audio', uploadData);
      const audioAsset = res?.data?.audioAsset;

      if (audioAsset) {
        const assetId = audioAsset.id || audioAsset._id;
        const assetUrl = audioAsset.url || `/api/v1/audio/${assetId}`;
        setFormData((prev) => ({ ...prev, audioAssetId: assetId, audioUrl: assetUrl }));
        setUploadedAudioInfo({ ...audioAsset, id: assetId, url: assetUrl });
      }
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tải file âm thanh lên hệ thống');
    } finally {
      setAudioUploading(false);
    }
  }

  // Questions handler for MCQ
  function handleQuestionChange(index, field, value) {
    const newQuestions = [...formData.questions];
    newQuestions[index][field] = value;
    setFormData({ ...formData, questions: newQuestions });
  }

  function handleOptionChange(qIndex, optIndex, value) {
    const newQuestions = [...formData.questions];
    const newOptions = [...newQuestions[qIndex].options];
    newOptions[optIndex] = value;
    newQuestions[qIndex].options = newOptions;
    setFormData({ ...formData, questions: newQuestions });
  }

  function handleAddQuestion() {
    if (formData.type === 'listening_mcq') {
      setFormData({
        ...formData,
        questions: [
          ...formData.questions,
          {
            prompt: '',
            options: ['', '', '', ''],
            correctAnswers: [''],
            explanation: '',
          },
        ],
      });
    } else if (formData.type === 'listening_fill_blank') {
      setFormData({
        ...formData,
        questions: [
          ...formData.questions,
          {
            prompt: 'Architecture is about creating spaces that ___ people.',
            options: [],
            correctAnswers: [''],
            explanation: '',
          },
        ],
      });
    }
  }

  function handleRemoveQuestion(index) {
    if (formData.questions.length <= 1) return;
    const newQuestions = formData.questions.filter((_, i) => i !== index);
    setFormData({ ...formData, questions: newQuestions });
  }

  // Submit Create Exercise
  async function handleCreateSubmit(e) {
    e.preventDefault();
    if (!formData.topicId) {
      setFormError('Vui lòng chọn chủ đề cho bài tập');
      return;
    }
    if (!formData.title.trim()) {
      setFormError('Tiêu đề bài tập không được để trống');
      return;
    }

    try {
      setFormSubmitting(true);
      setFormError(null);

      // Clean questions
      let payloadQuestions = [];
      if (formData.type === 'listening_mcq') {
        payloadQuestions = formData.questions.map((q) => ({
          prompt: q.prompt.trim(),
          options: q.options.map((opt) => opt.trim()).filter(Boolean),
          correctAnswers: q.correctAnswers.map((ans) => ans.trim()).filter(Boolean),
          explanation: q.explanation.trim(),
        }));
      } else if (formData.type === 'listening_fill_blank') {
        payloadQuestions = formData.questions.map((q) => ({
          prompt: q.prompt.trim(),
          options: [],
          correctAnswers: q.correctAnswers[0]
            ? q.correctAnswers[0]
              .split(',')
              .map((s) => s.trim())
              .filter(Boolean)
            : [],
          explanation: q.explanation.trim(),
        }));
      }

      const payload = {
        topicId: formData.topicId,
        title: formData.title.trim(),
        type: formData.type,
        instructions: formData.instructions.trim(),
        level: Number(formData.level),
        order: Number(formData.order),
        audioAssetId: formData.audioAssetId || null,
        isDemo: Boolean(formData.isDemo),
        questions: payloadQuestions,
        speaking:
          formData.type === 'speaking_shadowing'
            ? (() => {
                const targetText = formData.speaking.targetText.trim();
                const contextVietnamese = formData.speaking.contextVietnamese?.trim() || '';
                const rawSentences = targetText
                  .split(/(?<=[.!?])\s+|\n+/)
                  .map((s) => s.trim())
                  .filter((s) => s.length > 0);
                const rawVi = contextVietnamese
                  .split(/(?<=[.!?])\s+|\n+/)
                  .map((s) => s.trim())
                  .filter((s) => s.length > 0);
                const sentences = rawSentences.map((text, idx) => ({
                  sentenceIndex: idx + 1,
                  text,
                  translation: rawVi[idx] || '',
                  hint: '',
                  maxSeconds: Math.min(60, Math.max(8, Math.round(text.split(/\s+/).length * 1.5) + 5)),
                }));
                return {
                  targetText,
                  maxSeconds: Number(formData.speaking.maxSeconds) || 30,
                  contextVietnamese,
                  sentences,
                };
              })()
            : undefined,
      };

      await api.post('/admin/exercises', payload);

      setIsCreateModalOpen(false);
      setActionSuccess('Tạo bài tập mới thành công ở trạng thái Nháp!');
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      setFormError(err.message || 'Lỗi khi tạo bài tập');
    } finally {
      setFormSubmitting(false);
    }
  }

  // Publish Exercise
  async function handlePublishExercise(id) {
    try {
      setError(null);
      await api.post(`/admin/exercises/${id}/publish`);
      setActionSuccess('Đã công bố bài tập thành công!');
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      // Backend returns 422 with descriptive validation details
      setError(`Không thể công bố bài tập: ${err.message}`);
    }
  }

  // Hide Exercise
  async function handleHideExercise(id) {
    try {
      setError(null);
      await api.post(`/admin/exercises/${id}/hide`);
      setActionSuccess('Đã chuyển bài tập sang trạng thái ẩn!');
      setTimeout(() => setActionSuccess(null), 4000);
      fetchData();
    } catch (err) {
      setError(err.message || 'Không thể ẩn bài tập');
    }
  }

  // View Details
  function handleViewDetails(ex) {
    setSelectedExercise(ex);
    setIsDetailModalOpen(true);
  }

  // Helper to get Topic title
  function getTopicTitle(topicId) {
    const t = topics.find((item) => item._id === topicId);
    return t ? t.title : 'Chưa phân loại';
  }

  // Helper type label
  function getTypeBadge(type) {
    switch (type) {
      case 'listening_mcq':
        return (
          <span className="badge badge-info" style={{ display: 'inline-flex', alignItems: 'center', gap: '4px' }}>
            <Headphones size={12} />
            Nghe MCQ
          </span>
        );
      case 'listening_fill_blank':
        return (
          <span className="badge badge-warning" style={{ display: 'inline-flex', alignItems: 'center', gap: '4px' }}>
            <Headphones size={12} />
            Nghe điền từ
          </span>
        );
      case 'listening_word_order':
        return (
          <span className="badge badge-emerald" style={{ display: 'inline-flex', alignItems: 'center', gap: '4px' }}>
            <Headphones size={12} />
            Nghe sắp xếp từ
          </span>
        );
      case 'listening_image_choice':
        return (
          <span className="badge badge-sky" style={{ display: 'inline-flex', alignItems: 'center', gap: '4px' }}>
            <Headphones size={12} />
            Nghe chọn hình
          </span>
        );
      case 'speaking_shadowing':
        return (
          <span className="badge" style={{ backgroundColor: '#ecfdf5', color: '#047857', display: 'inline-flex', alignItems: 'center', gap: '4px' }}>
            <Mic size={12} />
            Nói Shadowing
          </span>
        );
      default:
        return <span className="badge badge-secondary">{type}</span>;
    }
  }

  return (
    <div>
      <div className="page-header">
        <div>
          <h1 className="page-title">Quản lý Bài học & Bài tập</h1>
          <p className="page-subtitle">
            Học liệu 3 phương pháp MVP: Nghe trắc nghiệm, Nghe điền từ và Nói Shadowing.
          </p>
        </div>
        <button onClick={handleOpenCreate} className="btn btn-primary">
          <Plus size={18} />
          <span>Tạo bài tập mới</span>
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

      {/* Filters Bar */}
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
          <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: '12px' }}>
            {/* Filter by Topic */}
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <Filter size={16} color="var(--text-muted)" />
              <select
                value={topicFilter}
                onChange={(e) => setTopicFilter(e.target.value)}
                className="form-control"
                style={{ minWidth: '180px' }}
              >
                <option value="">Tất cả chủ đề</option>
                {topics.map((t) => (
                  <option key={t._id} value={t._id}>
                    {t.title}
                  </option>
                ))}
              </select>
            </div>

            {/* Filter by Type */}
            <select
              value={typeFilter}
              onChange={(e) => setTypeFilter(e.target.value)}
              className="form-control"
              style={{ width: '160px' }}
            >
              <option value="">Tất cả loại bài</option>
              <option value="listening_mcq">Nghe trắc nghiệm (MCQ)</option>
              <option value="listening_fill_blank">Nghe điền từ</option>
              <option value="listening_word_order">Nghe sắp xếp từ</option>
              <option value="listening_image_choice">Nghe chọn hình</option>
              <option value="speaking_shadowing">Nói Shadowing</option>
            </select>

            {/* Filter by Status */}
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="form-control"
              style={{ width: '150px' }}
            >
              <option value="">Tất cả trạng thái</option>
              <option value="draft">Bản nháp</option>
              <option value="published">Đã công bố</option>
              <option value="hidden">Đang ẩn</option>
            </select>
          </div>

          <button
            onClick={fetchData}
            className="btn btn-secondary btn-sm"
            disabled={loading}
            title="Làm mới danh sách"
          >
            <RefreshCw size={16} className={loading ? 'spin' : ''} />
            <span>Làm mới</span>
          </button>
        </div>
      </div>

      {/* Exercises Table */}
      <div className="card">
        {loading && exercises.length === 0 ? (
          <div style={{ padding: '48px', textAlign: 'center', color: 'var(--text-muted)' }}>
            <div className="spin" style={{ display: 'inline-block', marginBottom: '8px' }}>
              <RefreshCw size={24} />
            </div>
            <p>Đang tải danh sách bài tập...</p>
          </div>
        ) : exercises.length === 0 ? (
          <div style={{ padding: '48px', textAlign: 'center', color: 'var(--text-muted)' }}>
            <FileCheck2 size={36} style={{ marginBottom: '12px', opacity: 0.4 }} />
            <p style={{ fontWeight: 600, fontSize: '1rem', color: 'var(--text-main)' }}>
              Không tìm thấy bài tập nào
            </p>
            <p style={{ fontSize: '0.875rem' }}>
              {topicFilter || typeFilter || statusFilter
                ? 'Thử thay đổi điều kiện lọc.'
                : 'Chưa có bài tập nào. Hãy tạo bài tập đầu tiên cho sinh viên!'}
            </p>
          </div>
        ) : (
          <div className="table-responsive">
            <table className="table">
              <thead>
                <tr>
                  <th style={{ width: '50px', textAlign: 'center' }}>#</th>
                  <th>Tiêu đề bài tập</th>
                  <th style={{ width: '180px' }}>Chủ đề</th>
                  <th style={{ width: '140px' }}>Loại bài</th>
                  <th style={{ width: '100px', textAlign: 'center' }}>Audio MP3</th>
                  <th style={{ width: '110px', textAlign: 'center' }}>Trạng thái</th>
                  <th style={{ width: '80px', textAlign: 'center' }}>Demo</th>
                  <th style={{ width: '180px', textAlign: 'right' }}>Thao tác</th>
                </tr>
              </thead>
              <tbody>
                {exercises.map((ex) => (
                  <tr key={ex._id}>
                    <td style={{ textAlign: 'center', fontWeight: 600, color: 'var(--text-muted)' }}>
                      {ex.order}
                    </td>
                    <td>
                      <div style={{ fontWeight: 600, color: 'var(--text-main)' }}>{ex.title}</div>
                      <div style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                        Level {ex.level || 1} • {new Date(ex.createdAt).toLocaleDateString('vi-VN')}
                      </div>
                    </td>
                    <td style={{ fontSize: '0.875rem', color: 'var(--text-main)' }}>
                      {getTopicTitle(ex.topicId)}
                    </td>
                    <td>{getTypeBadge(ex.type)}</td>
                    <td style={{ textAlign: 'center' }}>
                      {ex.type.startsWith('listening_') ? (
                        ex.audioAssetId ? (
                          <span
                            className="badge badge-success"
                            style={{ fontSize: '0.75rem', display: 'inline-flex', alignItems: 'center', gap: '2px' }}
                            title="File audio đã sẵn sàng"
                          >
                            <Music size={12} /> Có MP3
                          </span>
                        ) : (
                          <span
                            className="badge badge-danger"
                            style={{ fontSize: '0.75rem' }}
                            title="Chưa gắn file audio MP3 (Cần bổ sung trước khi công bố)"
                          >
                            Thiếu MP3
                          </span>
                        )
                      ) : (
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.8rem' }}>Không yêu cầu</span>
                      )}
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      {ex.status === 'published' && <span className="badge badge-success">Đã công bố</span>}
                      {ex.status === 'draft' && <span className="badge badge-warning">Bản nháp</span>}
                      {ex.status === 'hidden' && <span className="badge badge-danger">Đang ẩn</span>}
                    </td>
                    <td style={{ textAlign: 'center' }}>
                      {ex.isDemo ? (
                        <span
                          className="badge"
                          style={{ backgroundColor: '#e0e7ff', color: '#4338ca' }}
                          title="Nội dung Demo B3"
                        >
                          <Sparkles size={11} style={{ marginRight: '2px' }} />
                          Demo
                        </span>
                      ) : (
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.8rem' }}>—</span>
                      )}
                    </td>
                    <td style={{ textAlign: 'right' }}>
                      <div style={{ display: 'inline-flex', gap: '6px' }}>
                        <button
                          onClick={() => handleViewDetails(ex)}
                          className="btn btn-secondary btn-sm"
                          title="Xem chi tiết câu hỏi & đáp án"
                          style={{ padding: '6px 8px' }}
                        >
                          <Eye size={14} />
                        </button>

                        {ex.status !== 'published' ? (
                          <button
                            onClick={() => handlePublishExercise(ex._id)}
                            className="btn btn-primary btn-sm"
                            title="Công bố bài tập cho sinh viên"
                            style={{ padding: '6px 10px' }}
                          >
                            <CheckCircle size={14} />
                            <span>Công bố</span>
                          </button>
                        ) : (
                          <button
                            onClick={() => handleHideExercise(ex._id)}
                            className="btn btn-secondary btn-sm"
                            title="Tạm ẩn bài tập"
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

      {/* Modal: Tạo bài tập mới */}
      <Modal
        isOpen={isCreateModalOpen}
        onClose={() => !formSubmitting && setIsCreateModalOpen(false)}
        title="Tạo bài tập mới (MVP)"
        maxWidth="680px"
      >
        <form onSubmit={handleCreateSubmit}>
          {formError && (
            <div className="alert alert-danger" style={{ marginBottom: '16px' }}>
              <AlertCircle size={16} />
              <span>{formError}</span>
            </div>
          )}

          <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 0.8fr', gap: '16px' }}>
            <div className="form-group">
              <label className="form-label">
                Thuộc Chủ đề <span style={{ color: 'red' }}>*</span>
              </label>
              <select
                required
                value={formData.topicId}
                onChange={(e) => setFormData({ ...formData, topicId: e.target.value })}
                className="form-control"
              >
                <option value="">-- Chọn chủ đề --</option>
                {topics.map((t) => (
                  <option key={t._id} value={t._id}>
                    {t.title} (Level {t.level})
                  </option>
                ))}
              </select>
            </div>

            <div className="form-group">
              <label className="form-label">
                Phương pháp học <span style={{ color: 'red' }}>*</span>
              </label>
              <select
                value={formData.type}
                onChange={(e) => {
                  const newType = e.target.value;
                  setFormData({
                    ...formData,
                    type: newType,
                    questions:
                      newType === 'listening_fill_blank'
                        ? [
                          {
                            prompt: 'In architecture, form follows ___.',
                            options: [],
                            correctAnswers: ['function'],
                            explanation: '',
                          },
                        ]
                        : [
                          {
                            prompt: '',
                            options: ['', '', '', ''],
                            correctAnswers: [''],
                            explanation: '',
                          },
                        ],
                  });
                }}
                className="form-control"
              >
                <option value="listening_mcq">Nghe trắc nghiệm (MCQ)</option>
                <option value="listening_fill_blank">Nghe điền từ (Fill Blank)</option>
                <option value="speaking_shadowing">Luyện nói Shadowing</option>
              </select>
            </div>
          </div>

          <div className="form-group">
            <label className="form-label">
              Tiêu đề bài tập <span style={{ color: 'red' }}>*</span>
            </label>
            <input
              type="text"
              required
              placeholder="VD: Identifying Studio Equipment / Pitching Floor Plan"
              value={formData.title}
              onChange={(e) => setFormData({ ...formData, title: e.target.value })}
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
              <label className="form-label">Thứ tự hiển thị trong chủ đề</label>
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
            <label className="form-label">Hướng dẫn làm bài (Instructions)</label>
            <input
              type="text"
              placeholder="VD: Listen carefully to the conversation and choose the correct answer."
              value={formData.instructions}
              onChange={(e) => setFormData({ ...formData, instructions: e.target.value })}
              className="form-control"
            />
          </div>

          {/* AUDIO UPLOAD (Bắt buộc với bài nghe) */}
          {formData.type.startsWith('listening_') && (
            <div
              style={{
                backgroundColor: 'var(--bg-main)',
                border: '1px dashed var(--border)',
                borderRadius: '8px',
                padding: '16px',
                marginBottom: '16px',
              }}
            >
              <div
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  marginBottom: '10px',
                }}
              >
                <label className="form-label" style={{ margin: 0, fontWeight: 600 }}>
                  <Music size={16} style={{ verticalAlign: 'middle', marginRight: '6px' }} />
                  File âm thanh MP3 (Giới hạn 5MB)
                </label>
                {audioUploading && (
                  <span style={{ fontSize: '0.8rem', color: 'var(--primary)' }}>
                    Đang tải file lên...
                  </span>
                )}
              </div>

              {uploadedAudioInfo ? (
                <div
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    padding: '8px 12px',
                    backgroundColor: '#f0fdf4',
                    border: '1px solid #bbf7d0',
                    borderRadius: '6px',
                    fontSize: '0.875rem',
                  }}
                >
                  <div>
                    <strong>{uploadedAudioInfo.originalName}</strong> (
                    {(uploadedAudioInfo.sizeBytes / 1024).toFixed(1)} KB)
                  </div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                    {(uploadedAudioInfo.url || formData.audioUrl) && (
                      <button
                        type="button"
                        onClick={() => togglePreviewAudio(uploadedAudioInfo.url || formData.audioUrl)}
                        className="btn btn-secondary btn-sm"
                        style={{ padding: '3px 8px', fontSize: '0.75rem', display: 'flex', alignItems: 'center', gap: '4px' }}
                      >
                        {isPlayingAudio ? <Pause size={12} /> : <Play size={12} />}
                        <span>{isPlayingAudio ? 'Dừng' : 'Nghe thử'}</span>
                      </button>
                    )}
                    <span style={{ color: '#16a34a', fontWeight: 600 }}>✓ Đã tải lên</span>
                  </div>
                </div>
              ) : (
                <input
                  type="file"
                  accept="audio/mp3,audio/mpeg"
                  onChange={handleAudioUpload}
                  disabled={audioUploading}
                  className="form-control"
                />
              )}
            </div>
          )}

          {/* NỘI DUNG BÀI NGHE MCQ */}
          {formData.type === 'listening_mcq' && (
            <div>
              <div
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  marginBottom: '12px',
                  borderBottom: '1px solid var(--border)',
                  paddingBottom: '8px',
                }}
              >
                <h4 style={{ margin: 0, fontSize: '0.95rem' }}>Danh sách câu hỏi trắc nghiệm</h4>
                <button
                  type="button"
                  onClick={handleAddQuestion}
                  className="btn btn-secondary btn-sm"
                >
                  <Plus size={14} /> Thêm câu hỏi
                </button>
              </div>

              {formData.questions.map((q, qIndex) => (
                <div
                  key={qIndex}
                  style={{
                    backgroundColor: 'var(--bg-main)',
                    border: '1px solid var(--border)',
                    borderRadius: '6px',
                    padding: '12px',
                    marginBottom: '12px',
                  }}
                >
                  <div
                    style={{
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      marginBottom: '8px',
                    }}
                  >
                    <strong>Câu hỏi {qIndex + 1}</strong>
                    {formData.questions.length > 1 && (
                      <button
                        type="button"
                        onClick={() => handleRemoveQuestion(qIndex)}
                        className="btn btn-secondary btn-sm"
                        style={{ color: '#ef4444', padding: '4px 6px' }}
                      >
                        <Trash2 size={14} />
                      </button>
                    )}
                  </div>

                  <div className="form-group">
                    <input
                      type="text"
                      placeholder="Nội dung câu hỏi (Prompt)"
                      value={q.prompt}
                      onChange={(e) => handleQuestionChange(qIndex, 'prompt', e.target.value)}
                      className="form-control"
                    />
                  </div>

                  <div
                    style={{
                      display: 'grid',
                      gridTemplateColumns: '1fr 1fr',
                      gap: '8px',
                      marginBottom: '8px',
                    }}
                  >
                    {q.options.map((opt, optIndex) => (
                      <div key={optIndex} style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                        <span style={{ fontSize: '0.8rem', width: '20px', fontWeight: 600 }}>
                          {String.fromCharCode(65 + optIndex)}.
                        </span>
                        <input
                          type="text"
                          placeholder={`Lựa chọn ${String.fromCharCode(65 + optIndex)}`}
                          value={opt}
                          onChange={(e) => handleOptionChange(qIndex, optIndex, e.target.value)}
                          className="form-control"
                        />
                      </div>
                    ))}
                  </div>

                  <div className="form-group">
                    <label className="form-label" style={{ fontSize: '0.8rem' }}>
                      Đáp án đúng (phải trùng khớp chính xác với 1 lựa chọn ở trên)
                    </label>
                    <input
                      type="text"
                      placeholder="Nhập nội dung đáp án đúng"
                      value={q.correctAnswers[0] || ''}
                      onChange={(e) =>
                        handleQuestionChange(qIndex, 'correctAnswers', [e.target.value])
                      }
                      className="form-control"
                    />
                  </div>

                  <div className="form-group" style={{ marginBottom: 0 }}>
                    <input
                      type="text"
                      placeholder="Giải thích đáp án (tùy chọn)"
                      value={q.explanation}
                      onChange={(e) => handleQuestionChange(qIndex, 'explanation', e.target.value)}
                      className="form-control"
                      style={{ fontSize: '0.85rem' }}
                    />
                  </div>
                </div>
              ))}
            </div>
          )}

          {/* NỘI DUNG BÀI NGHE ĐIỀN TỪ */}
          {formData.type === 'listening_fill_blank' && (
            <div>
              <div
                style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  marginBottom: '12px',
                  borderBottom: '1px solid var(--border)',
                  paddingBottom: '8px',
                }}
              >
                <h4 style={{ margin: 0, fontSize: '0.95rem' }}>Câu hỏi điền từ</h4>
                <button
                  type="button"
                  onClick={handleAddQuestion}
                  className="btn btn-secondary btn-sm"
                >
                  <Plus size={14} /> Thêm câu
                </button>
              </div>

              {formData.questions.map((q, qIndex) => (
                <div
                  key={qIndex}
                  style={{
                    backgroundColor: 'var(--bg-main)',
                    border: '1px solid var(--border)',
                    borderRadius: '6px',
                    padding: '12px',
                    marginBottom: '12px',
                  }}
                >
                  <div
                    style={{
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      marginBottom: '8px',
                    }}
                  >
                    <strong>Câu {qIndex + 1}</strong>
                    {formData.questions.length > 1 && (
                      <button
                        type="button"
                        onClick={() => handleRemoveQuestion(qIndex)}
                        className="btn btn-secondary btn-sm"
                        style={{ color: '#ef4444', padding: '4px 6px' }}
                      >
                        <Trash2 size={14} />
                      </button>
                    )}
                  </div>

                  <div className="form-group">
                    <label className="form-label" style={{ fontSize: '0.8rem' }}>
                      Đoạn văn (Bắt buộc chứa ký hiệu <strong>___</strong> ở chỗ trống cần điền)
                    </label>
                    <input
                      type="text"
                      value={q.prompt}
                      onChange={(e) => handleQuestionChange(qIndex, 'prompt', e.target.value)}
                      placeholder="VD: The architect is designing a sustainable ___ for the city."
                      className="form-control"
                    />
                  </div>

                  <div className="form-group">
                    <label className="form-label" style={{ fontSize: '0.8rem' }}>
                      Từ cần điền (Correct Answer - nếu có nhiều từ đồng nghĩa thì cách nhau bằng dấu
                      phẩy)
                    </label>
                    <input
                      type="text"
                      value={q.correctAnswers[0] || ''}
                      onChange={(e) =>
                        handleQuestionChange(qIndex, 'correctAnswers', [e.target.value])
                      }
                      placeholder="VD: building, complex"
                      className="form-control"
                    />
                  </div>
                </div>
              ))}
            </div>
          )}

          {/* NỘI DUNG BÀI NÓI SHADOWING */}
          {formData.type === 'speaking_shadowing' && (
            <div
              style={{
                backgroundColor: 'var(--bg-main)',
                border: '1px solid var(--border)',
                borderRadius: '8px',
                padding: '16px',
                marginBottom: '16px',
              }}
            >
              <h4 style={{ margin: '0 0 12px 0', fontSize: '0.95rem' }}>
                Cấu hình luyện nói Shadowing
              </h4>

              <div className="form-group">
                <label className="form-label">
                  Câu mẫu tiếng Anh (Target Text) <span style={{ color: 'red' }}>*</span>
                </label>
                <textarea
                  rows={3}
                  required
                  placeholder="VD: Good morning, I would like to present our conceptual design for the cultural center."
                  value={formData.speaking.targetText}
                  onChange={(e) =>
                    setFormData({
                      ...formData,
                      speaking: { ...formData.speaking, targetText: e.target.value },
                    })
                  }
                  className="form-control"
                />
              </div>

              <div className="form-group">
                <label className="form-label">Bản dịch tiếng Việt (Hỗ trợ sinh viên hiểu ngữ cảnh)</label>
                <input
                  type="text"
                  placeholder="VD: Xin chào, tôi muốn trình bày ý tưởng thiết kế cho trung tâm văn hóa."
                  value={formData.speaking.contextVietnamese}
                  onChange={(e) =>
                    setFormData({
                      ...formData,
                      speaking: { ...formData.speaking, contextVietnamese: e.target.value },
                    })
                  }
                  className="form-control"
                />
              </div>

              <div className="form-group" style={{ marginBottom: 0 }}>
                <label className="form-label">Thời lượng ghi âm tối đa (giây)</label>
                <input
                  type="number"
                  min="5"
                  max="120"
                  value={formData.speaking.maxSeconds}
                  onChange={(e) =>
                    setFormData({
                      ...formData,
                      speaking: { ...formData.speaking, maxSeconds: e.target.value },
                    })
                  }
                  className="form-control"
                  style={{ width: '120px' }}
                />
              </div>
            </div>
          )}

          <div className="form-group" style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            <input
              type="checkbox"
              id="create-ex-isDemo"
              checked={formData.isDemo}
              onChange={(e) => setFormData({ ...formData, isDemo: e.target.checked })}
              style={{ width: '16px', height: '16px', cursor: 'pointer' }}
            />
            <label
              htmlFor="create-ex-isDemo"
              style={{ fontSize: '0.875rem', cursor: 'pointer', userSelect: 'none' }}
            >
              Đánh dấu là bài tập Demo (B3)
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
              {formSubmitting ? 'Đang tạo...' : 'Tạo bài tập (Bản nháp)'}
            </button>
          </div>
        </form>
      </Modal>

      {/* Modal: Xem chi tiết bài tập */}
      <Modal
        isOpen={isDetailModalOpen}
        onClose={() => setIsDetailModalOpen(false)}
        title="Chi tiết bài tập"
        maxWidth="640px"
      >
        {selectedExercise && (
          <div>
            <div style={{ marginBottom: '16px' }}>
              <div style={{ fontSize: '1.1rem', fontWeight: 700, color: 'var(--text-main)' }}>
                {selectedExercise.title}
              </div>
              <div style={{ fontSize: '0.85rem', color: 'var(--text-muted)', marginTop: '4px' }}>
                Chủ đề: <strong>{getTopicTitle(selectedExercise.topicId)}</strong> | Loại:{' '}
                {getTypeBadge(selectedExercise.type)} | Level {selectedExercise.level || 1}
              </div>
            </div>

            {selectedExercise.instructions && (
              <div
                style={{
                  backgroundColor: 'var(--bg-main)',
                  padding: '10px 14px',
                  borderRadius: '6px',
                  fontSize: '0.875rem',
                  marginBottom: '16px',
                }}
              >
                <strong>Hướng dẫn:</strong> {selectedExercise.instructions}
              </div>
            )}

            {/* Chi tiết nói shadowing */}
            {selectedExercise.type === 'speaking_shadowing' && selectedExercise.speaking && (
              <div
                style={{
                  backgroundColor: '#f8fafc',
                  border: '1px solid var(--border)',
                  padding: '16px',
                  borderRadius: '8px',
                  marginBottom: '16px',
                }}
              >
                <div style={{ fontWeight: 600, color: 'var(--text-main)', marginBottom: '8px' }}>
                  Câu mẫu luyện nói (Target Text):
                </div>
                <div
                  style={{
                    fontSize: '1rem',
                    fontStyle: 'italic',
                    color: '#0f172a',
                    padding: '8px 12px',
                    backgroundColor: 'white',
                    borderRadius: '6px',
                    border: '1px solid var(--border)',
                  }}
                >
                  "{selectedExercise.speaking.targetText}"
                </div>

                {selectedExercise.speaking.contextVietnamese && (
                  <div style={{ marginTop: '10px', fontSize: '0.875rem', color: 'var(--text-muted)' }}>
                    Bản dịch: {selectedExercise.speaking.contextVietnamese}
                  </div>
                )}
                <div style={{ marginTop: '6px', fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                  Thời lượng ghi âm tối đa: {selectedExercise.speaking.maxSeconds || 30}s
                </div>
              </div>
            )}

            {/* Chi tiết câu hỏi bài nghe */}
            {selectedExercise.type.startsWith('listening_') &&
              selectedExercise.questions &&
              selectedExercise.questions.length > 0 && (
                <div>
                  <h4 style={{ fontSize: '0.95rem', marginBottom: '12px' }}>
                    Danh sách câu hỏi & Đáp án chuẩn (Admin view):
                  </h4>
                  {selectedExercise.questions.map((q, idx) => (
                    <div
                      key={idx}
                      style={{
                        border: '1px solid var(--border)',
                        padding: '12px',
                        borderRadius: '6px',
                        marginBottom: '10px',
                      }}
                    >
                      <div style={{ fontWeight: 600, marginBottom: '6px' }}>
                        Câu {idx + 1}: {q.prompt}
                      </div>

                      {q.options && q.options.length > 0 && (
                        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '6px', margin: '8px 0' }}>
                          {q.options.map((opt, oIdx) => (
                            <div
                              key={oIdx}
                              style={{
                                fontSize: '0.85rem',
                                padding: '4px 8px',
                                borderRadius: '4px',
                                backgroundColor: q.correctAnswers?.includes(opt) ? '#dcfce7' : 'var(--bg-main)',
                                color: q.correctAnswers?.includes(opt) ? '#166534' : 'var(--text-main)',
                                fontWeight: q.correctAnswers?.includes(opt) ? 600 : 400,
                              }}
                            >
                              {String.fromCharCode(65 + oIdx)}. {opt}{' '}
                              {q.correctAnswers?.includes(opt) && '✓'}
                            </div>
                          ))}
                        </div>
                      )}

                      <div style={{ fontSize: '0.85rem', color: '#16a34a', fontWeight: 600, marginTop: '6px' }}>
                        Đáp án đúng: {q.correctAnswers?.join(', ')}
                      </div>

                      {q.explanation && (
                        <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)', marginTop: '4px' }}>
                          Giải thích: {q.explanation}
                        </div>
                      )}
                    </div>
                  ))}
                </div>
              )}

            <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: '20px' }}>
              <button
                type="button"
                className="btn btn-secondary"
                onClick={() => setIsDetailModalOpen(false)}
              >
                Đóng
              </button>
            </div>
          </div>
        )}
      </Modal>
    </div>
  );
}
