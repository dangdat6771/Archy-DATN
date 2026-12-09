import React, { useEffect, useMemo, useState } from 'react';
import {
  Zap,
  Mic,
  Plus,
  Save,
  Trash2,
  CheckCircle2,
  AlertTriangle,
  RefreshCw,
  BookOpen,
  ListChecks,
  TextCursorInput,
  ArrowUpDown,
  ArrowRight,
  ArrowLeft,
  Sparkles,
  Check,
  Wand2,
} from 'lucide-react';
import { api } from '../core/api/client';
import Modal from '../components/Modal';

const TARGET_PER_TYPE = 2;

const CHALLENGE_TYPES = [
  {
    id: 'listening_mcq',
    shortLabel: 'Trắc nghiệm',
    label: 'Nghe trả lời trắc nghiệm',
    guide: 'Soạn 2 câu hỏi trắc nghiệm 4 đáp án A, B, C, D và tích chọn đáp án đúng.',
    icon: ListChecks,
    color: '#2563eb',
    softBg: '#eff6ff',
    border: '#bfdbfe',
    defaultStage: 'understand',
  },
  {
    id: 'listening_fill_blank',
    shortLabel: 'Điền từ',
    label: 'Nghe điền từ còn thiếu',
    guide: 'Soạn 2 câu có chỗ trống ___ (bạn có thể bấm trực tiếp vào một từ trong câu để đục lỗ nhanh).',
    icon: TextCursorInput,
    color: '#0d9488',
    softBg: '#f0fdfa',
    border: '#99f6e4',
    defaultStage: 'understand',
  },
  {
    id: 'listening_word_order',
    shortLabel: 'Sắp xếp từ',
    label: 'Nghe sắp xếp thứ tự',
    guide: 'Soạn 2 câu tiếng Anh hoàn chỉnh; hệ thống tự tách thành các ô từ xáo trộn cho sinh viên sắp xếp.',
    icon: ArrowUpDown,
    color: '#7c3aed',
    softBg: '#f5f3ff',
    border: '#ddd6fe',
    defaultStage: 'apply',
  },
  {
    id: 'speaking_shadowing',
    shortLabel: 'Nói Shadowing',
    label: 'Nói Shadowing',
    guide: 'Soạn 2 câu tiếng Anh mẫu ngắn gọn, rõ nhịp để sinh viên nghe và lặp lại.',
    icon: Mic,
    color: '#db2777',
    softBg: '#fdf2f8',
    border: '#fbcfe8',
    defaultStage: 'familiarize',
  },
];

function inferType(q) {
  const t = String(q?.exerciseType || q?.type || '').trim();
  if (CHALLENGE_TYPES.some((c) => c.id === t)) return t;
  if (q?.skill === 'speaking') return 'speaking_shadowing';
  return 'listening_mcq';
}

function createEmptyQuestion(typeId) {
  const id = `qb_${typeId}_${Date.now()}_${Math.floor(Math.random() * 1000)}`;
  if (typeId === 'listening_mcq') {
    return {
      id,
      exerciseType: 'listening_mcq',
      skill: 'listening',
      stage: 'understand',
      prompt: '',
      promptVi: '',
      options: ['', '', '', ''],
      correctIndex: 0,
      explanation: '',
    };
  }
  if (typeId === 'listening_fill_blank') {
    return {
      id,
      exerciseType: 'listening_fill_blank',
      skill: 'listening',
      stage: 'understand',
      prompt: '',
      promptVi: '',
      answer: '',
      acceptedVariants: [],
      explanation: '',
    };
  }
  if (typeId === 'listening_word_order') {
    return {
      id,
      exerciseType: 'listening_word_order',
      skill: 'listening',
      stage: 'apply',
      sentence: '',
      translation: '',
    };
  }
  return {
    id,
    exerciseType: 'speaking_shadowing',
    skill: 'speaking',
    stage: 'familiarize',
    text: '',
    textVi: '',
    hint: '',
  };
}

function isQuestionComplete(q) {
  const t = inferType(q);
  if (t === 'listening_mcq') {
    return (
      Boolean(String(q.prompt || '').trim()) &&
      Array.isArray(q.options) &&
      q.options.length === 4 &&
      q.options.every((o) => String(o || '').trim().length > 0)
    );
  }
  if (t === 'listening_fill_blank') {
    return Boolean(String(q.prompt || '').trim()) && Boolean(String(q.answer || '').trim());
  }
  if (t === 'listening_word_order') {
    const words = String(q.sentence || '').trim().split(/\s+/).filter(Boolean);
    return words.length >= 2;
  }
  return Boolean(String(q.text || '').trim());
}

export default function ChallengeBankPage() {
  const [topics, setTopics] = useState([]);
  const [topicExercises, setTopicExercises] = useState([]);
  const [selectedTopicId, setSelectedTopicId] = useState('');
  const [selectedLessonId, setSelectedLessonId] = useState('');
  const [activeTypeId, setActiveTypeId] = useState('listening_mcq');
  const [questions, setQuestions] = useState([]);

  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [dirty, setDirty] = useState(false);
  const [toast, setToast] = useState(null);

  // Import from existing practice exercises modal
  const [showImportModal, setShowImportModal] = useState(false);

  // New pathway lesson modal
  const [showNewLessonModal, setShowNewLessonModal] = useState(false);
  const [newLessonForm, setNewLessonForm] = useState({
    title: '',
    titleVi: '',
    difficultyLabel: 'Dễ',
    cefrLevel: 'A1',
    description: '',
  });
  const [creatingLesson, setCreatingLesson] = useState(false);

  function showNotice(type, text) {
    setToast({ type, text });
    setTimeout(() => setToast(null), 3500);
  }

  async function loadTopicExercises(topicId) {
    if (!topicId) {
      setTopicExercises([]);
      return;
    }
    try {
      const res = await api.get(`/admin/exercises?topicId=${topicId}&limit=100`);
      setTopicExercises(res?.data?.items || []);
    } catch {
      setTopicExercises([]);
    }
  }

  async function loadData(keepTopicId, keepLessonId) {
    setLoading(true);
    try {
      const res = await api.get('/admin/pathway/topics');
      const list = Array.isArray(res?.data) ? res.data : [];
      setTopics(list);

      const targetTopic =
        list.find((t) => t.id === (keepTopicId || selectedTopicId)) || list[0];
      if (targetTopic) {
        setSelectedTopicId(targetTopic.id);
        loadTopicExercises(targetTopic.id);
        const targetLesson =
          targetTopic.lessons.find((l) => l.id === (keepLessonId || selectedLessonId)) ||
          targetTopic.lessons[0];
        if (targetLesson) {
          setSelectedLessonId(targetLesson.id);
          const bank = Array.isArray(targetLesson.questionBank)
            ? JSON.parse(JSON.stringify(targetLesson.questionBank)).map((q) => ({
                ...q,
                exerciseType: inferType(q),
              }))
            : [];
          setQuestions(bank);
        } else {
          setSelectedLessonId('');
          setQuestions([]);
        }
      } else {
        setSelectedTopicId('');
        setSelectedLessonId('');
        setQuestions([]);
      }
      setDirty(false);
    } catch (err) {
      showNotice('error', err?.message || 'Không thể tải danh sách ngân hàng Thi vượt.');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadData();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const currentTopic = topics.find((t) => t.id === selectedTopicId) || null;
  const currentLesson =
    currentTopic?.lessons?.find((l) => l.id === selectedLessonId) || null;

  const activeTypeIndex = CHALLENGE_TYPES.findIndex((c) => c.id === activeTypeId);
  const activeTypeMeta = CHALLENGE_TYPES[activeTypeIndex] || CHALLENGE_TYPES[0];

  const questionsByType = useMemo(() => {
    const map = {
      listening_mcq: [],
      listening_fill_blank: [],
      listening_word_order: [],
      speaking_shadowing: [],
    };
    for (const q of questions) {
      const t = inferType(q);
      if (map[t]) map[t].push(q);
    }
    return map;
  }, [questions]);

  const activeQuestions = questionsByType[activeTypeId] || [];

  const readyTypeCount = CHALLENGE_TYPES.filter((type) => {
    const completed = (questionsByType[type.id] || []).filter(isQuestionComplete).length;
    return completed >= TARGET_PER_TYPE;
  }).length;

  const totalCompletedCount = CHALLENGE_TYPES.reduce((sum, type) => {
    const completed = (questionsByType[type.id] || []).filter(isQuestionComplete).length;
    return sum + Math.min(TARGET_PER_TYPE, completed);
  }, 0);

  function handleSelectTopic(topicId) {
    setSelectedTopicId(topicId);
    loadTopicExercises(topicId);
    const topic = topics.find((t) => t.id === topicId);
    const firstLesson = topic?.lessons?.[0] || null;
    setSelectedLessonId(firstLesson?.id || '');
    setQuestions(
      firstLesson && Array.isArray(firstLesson.questionBank)
        ? JSON.parse(JSON.stringify(firstLesson.questionBank)).map((q) => ({
            ...q,
            exerciseType: inferType(q),
          }))
        : []
    );
    setDirty(false);
  }

  function handleSelectLesson(lesson) {
    setSelectedLessonId(lesson.id);
    setQuestions(
      Array.isArray(lesson.questionBank)
        ? JSON.parse(JSON.stringify(lesson.questionBank)).map((q) => ({
            ...q,
            exerciseType: inferType(q),
          }))
        : []
    );
    setDirty(false);
  }

  function handleAddQuestion(typeId = activeTypeId) {
    setQuestions((prev) => [...prev, createEmptyQuestion(typeId)]);
    setDirty(true);
  }

  function handleEnsureTwoSlots(typeId = activeTypeId) {
    const existing = questionsByType[typeId]?.length || 0;
    const needed = Math.max(0, TARGET_PER_TYPE - existing);
    if (needed === 0) return;
    const extras = Array.from({ length: needed }, () => createEmptyQuestion(typeId));
    setQuestions((prev) => [...prev, ...extras]);
    setDirty(true);
  }

  function updateQuestion(id, patch) {
    setQuestions((prev) => prev.map((q) => (q.id === id ? { ...q, ...patch } : q)));
    setDirty(true);
  }

  function updateMcqOption(id, optIdx, value) {
    setQuestions((prev) =>
      prev.map((q) => {
        if (q.id !== id) return q;
        const next = [...(q.options || ['', '', '', ''])];
        while (next.length < 4) next.push('');
        next[optIdx] = value;
        return { ...q, options: next };
      })
    );
    setDirty(true);
  }

  function deleteQuestion(id) {
    setQuestions((prev) => prev.filter((q) => q.id !== id));
    setDirty(true);
  }

  // Đục lỗ nhanh 1 từ trong câu Điền từ còn thiếu
  function handleQuickBlankWord(q, wordIndex) {
    const tokens = String(q.prompt || '').trim().split(/\s+/).filter(Boolean);
    if (!tokens[wordIndex]) return;
    const rawToken = tokens[wordIndex];
    const cleanWord = rawToken.replace(/^[^A-Za-z0-9']+|[^A-Za-z0-9']+$/g, '');
    if (!cleanWord || rawToken.includes('___')) return;
    const punctuationAfter = rawToken.slice(rawToken.indexOf(cleanWord) + cleanWord.length);
    const punctuationBefore = rawToken.slice(0, rawToken.indexOf(cleanWord));
    tokens[wordIndex] = `${punctuationBefore}___${punctuationAfter}`;
    const nextPrompt = tokens.join(' ');
    const nextAnswer = q.answer?.trim() ? `${q.answer.trim()}, ${cleanWord}` : cleanWord;
    updateQuestion(q.id, { prompt: nextPrompt, answer: nextAnswer });
  }

  // Lấy danh sách câu hỏi gợi ý từ các bài luyện tập cùng dạng trong chủ đề
  const importCandidates = useMemo(() => {
    const matchingExercises = topicExercises.filter((ex) => ex.type === activeTypeId);
    const results = [];

    for (const ex of matchingExercises) {
      if (activeTypeId === 'listening_mcq') {
        for (const q of ex.questions || []) {
          const opts = (q.options || []).map((o) =>
            typeof o === 'string' ? o : o?.en || o?.text || o?.label || ''
          );
          while (opts.length < 4) opts.push('');
          const corrStr = (q.correctAnswers && q.correctAnswers[0]) || q.correctAnswer || '';
          const corrIdx = Math.max(
            0,
            opts.findIndex((o) => o.toLowerCase() === String(corrStr).toLowerCase())
          );
          results.push({
            sourceTitle: ex.title,
            preview: q.prompt || '',
            subPreview: q.promptVi || opts[corrIdx] || '',
            item: {
              ...createEmptyQuestion('listening_mcq'),
              prompt: q.prompt || '',
              promptVi: q.promptVi || '',
              options: opts.slice(0, 4),
              correctIndex: corrIdx,
              explanation: q.explanation || '',
            },
          });
        }
      } else if (activeTypeId === 'listening_fill_blank') {
        for (const q of ex.questions || []) {
          const answers = Array.isArray(q.correctAnswers) ? q.correctAnswers : [];
          results.push({
            sourceTitle: ex.title,
            preview: q.prompt || '',
            subPreview: answers[0] ? `Đáp án: ${answers[0]}` : '',
            item: {
              ...createEmptyQuestion('listening_fill_blank'),
              prompt: q.prompt || '',
              promptVi: q.promptVi || '',
              answer: answers[0] || '',
              acceptedVariants: answers.slice(1),
              explanation: q.explanation || '',
            },
          });
        }
      } else if (activeTypeId === 'listening_word_order') {
        for (const q of ex.questions || []) {
          const sentence = q.sentence || q.correctSentence || q.prompt || '';
          if (!sentence.trim()) continue;
          results.push({
            sourceTitle: ex.title,
            preview: sentence,
            subPreview: q.translation || q.promptVi || '',
            item: {
              ...createEmptyQuestion('listening_word_order'),
              sentence,
              translation: q.translation || q.promptVi || '',
            },
          });
        }
      } else if (activeTypeId === 'speaking_shadowing') {
        for (const s of ex.speaking?.sentences || []) {
          if (!s?.text?.trim()) continue;
          results.push({
            sourceTitle: ex.title,
            preview: s.text,
            subPreview: s.translation || '',
            item: {
              ...createEmptyQuestion('speaking_shadowing'),
              text: s.text,
              textVi: s.translation || '',
              hint: s.hint || '',
            },
          });
        }
      }
    }
    return results;
  }, [topicExercises, activeTypeId]);

  function handleImportCandidate(candidate) {
    setQuestions((prev) => [...prev, { ...candidate.item, id: createEmptyQuestion(activeTypeId).id }]);
    setDirty(true);
    setShowImportModal(false);
    showNotice('success', `Đã chèn 1 câu vào mục ${activeTypeMeta.shortLabel}!`);
  }

  async function handleSaveBank() {
    if (!currentLesson) return;

    // Kiểm tra dữ liệu các câu đã thêm
    for (const typeMeta of CHALLENGE_TYPES) {
      const list = questionsByType[typeMeta.id] || [];
      for (let i = 0; i < list.length; i++) {
        const q = list[i];
        if (!isQuestionComplete(q)) {
          setActiveTypeId(typeMeta.id);
          showNotice(
            'error',
            `${typeMeta.shortLabel} · Câu ${i + 1} chưa điền đầy đủ nội dung bắt buộc.`
          );
          return;
        }
      }
    }

    setSaving(true);
    try {
      await api.put(`/admin/pathway/lessons/${currentLesson.id}/challenge-bank`, {
        questionBank: questions,
      });
      showNotice('success', 'Đã lưu ngân hàng Thi vượt thành công!');
      await loadData(selectedTopicId, currentLesson.id);
    } catch (err) {
      showNotice('error', err?.message || 'Lỗi khi lưu ngân hàng Thi vượt.');
    } finally {
      setSaving(false);
    }
  }

  async function handleCreateLesson(e) {
    e.preventDefault();
    if (!currentTopic) return;
    if (!newLessonForm.title.trim() || !newLessonForm.titleVi.trim()) {
      showNotice('error', 'Vui lòng nhập tên tiếng Anh và tên tiếng Việt của bài học.');
      return;
    }
    setCreatingLesson(true);
    try {
      const res = await api.post(`/admin/pathway/topics/${currentTopic.id}/lessons`, newLessonForm);
      const created = res?.data;
      setShowNewLessonModal(false);
      setNewLessonForm({
        title: '',
        titleVi: '',
        difficultyLabel: 'Dễ',
        cefrLevel: currentTopic.cefrLevel || 'A1',
        description: '',
      });
      showNotice('success', 'Đã thêm bài học lộ trình mới!');
      await loadData(currentTopic.id, created?.id);
    } catch (err) {
      showNotice('error', err?.message || 'Không thể tạo bài học lộ trình.');
    } finally {
      setCreatingLesson(false);
    }
  }

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '18px', maxWidth: '1160px' }}>
      {/* 1. HEADER GỌN GÀNG */}
      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          flexWrap: 'wrap',
          gap: '12px',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
          <div
            style={{
              width: '42px',
              height: '42px',
              borderRadius: '13px',
              background: 'linear-gradient(135deg, #f59e0b 0%, #f97316 100%)',
              color: '#fff',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              boxShadow: '0 4px 12px rgba(245, 158, 11, 0.25)',
            }}
          >
            <Zap size={21} />
          </div>
          <div>
            <h1 style={{ margin: 0, fontSize: '1.45rem', fontWeight: 800, color: 'var(--text-main)' }}>
              Soạn Ngân hàng Thi vượt
            </h1>
            <p style={{ margin: '2px 0 0', fontSize: '0.86rem', color: 'var(--text-muted)' }}>
              Mỗi dạng bài cần <strong>2 câu</strong> (Trắc nghiệm · Điền từ · Sắp xếp từ · Nói Shadowing) — bấm từng thẻ để soạn tập trung.
            </p>
          </div>
        </div>

        <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
          <button
            className="btn btn-secondary btn-sm"
            onClick={() => loadData(selectedTopicId, selectedLessonId)}
            disabled={loading}
          >
            <RefreshCw size={15} className={loading ? 'spin' : ''} />
            <span>Làm mới</span>
          </button>

          {currentLesson && (
            <button
              className="btn btn-primary"
              onClick={handleSaveBank}
              disabled={saving}
              style={{
                padding: '9px 18px',
                borderRadius: '11px',
                fontWeight: 700,
                boxShadow: dirty ? '0 4px 14px rgba(79, 70, 229, 0.35)' : undefined,
              }}
            >
              <Save size={16} />
              <span>{saving ? 'Đang lưu...' : dirty ? 'Lưu thay đổi •' : 'Lưu ngân hàng'}</span>
            </button>
          )}
        </div>
      </div>

      {/* TOAST */}
      {toast && (
        <div
          style={{
            padding: '11px 16px',
            borderRadius: '12px',
            display: 'flex',
            alignItems: 'center',
            gap: '10px',
            fontWeight: 600,
            fontSize: '0.88rem',
            background: toast.type === 'success' ? '#ecfdf5' : '#fef2f2',
            color: toast.type === 'success' ? '#047857' : '#b91c1c',
            border: `1px solid ${toast.type === 'success' ? '#a7f3d0' : '#fecaca'}`,
          }}
        >
          {toast.type === 'success' ? <CheckCircle2 size={18} /> : <AlertTriangle size={18} />}
          <span>{toast.text}</span>
        </div>
      )}

      {loading ? (
        <div className="card" style={{ padding: '56px', textAlign: 'center', color: 'var(--text-muted)' }}>
          <RefreshCw size={26} className="spin" style={{ marginBottom: '10px', color: 'var(--primary)' }} />
          <div style={{ fontWeight: 600 }}>Đang tải dữ liệu ngân hàng Thi vượt...</div>
        </div>
      ) : (
        <>
          {/* 2. THANH CHỌN CHỦ ĐỀ & BÀI HỌC (1 HÀNG GỌN GÀNG, DÀNH TOÀN BỘ KHÔNG GIAN CHO SOẠN THẢO) */}
          <div
            className="card"
            style={{
              padding: '14px 18px',
              borderRadius: '16px',
              display: 'flex',
              flexDirection: 'column',
              gap: '12px',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '14px', flexWrap: 'wrap' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '8px', minWidth: '240px' }}>
                <BookOpen size={16} color="var(--primary)" />
                <span style={{ fontSize: '0.8rem', fontWeight: 800, color: 'var(--text-muted)', whiteSpace: 'nowrap' }}>
                  Chủ đề:
                </span>
                <select
                  value={selectedTopicId}
                  onChange={(e) => handleSelectTopic(e.target.value)}
                  className="form-control"
                  style={{ padding: '7px 12px', fontSize: '0.88rem', fontWeight: 700, minWidth: '200px' }}
                >
                  {topics.map((t) => (
                    <option key={t.id} value={t.id}>
                      {t.title} {t.titleVi ? `(${t.titleVi})` : ''}
                    </option>
                  ))}
                </select>
              </div>

              <div style={{ height: '24px', width: '1px', background: 'var(--border)' }} />

              <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flex: 1, flexWrap: 'wrap' }}>
                <span style={{ fontSize: '0.8rem', fontWeight: 800, color: 'var(--text-muted)' }}>
                  Bài học:
                </span>

                {(currentTopic?.lessons || []).map((l) => {
                  const active = l.id === selectedLessonId;
                  return (
                    <button
                      key={l.id}
                      type="button"
                      onClick={() => handleSelectLesson(l)}
                      style={{
                        padding: '6px 13px',
                        borderRadius: '99px',
                        fontSize: '0.82rem',
                        fontWeight: 700,
                        cursor: 'pointer',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '6px',
                        border: active ? '2px solid var(--primary)' : '1px solid var(--border)',
                        background: active ? '#eef2ff' : '#fff',
                        color: active ? 'var(--primary)' : 'var(--text-main)',
                        transition: 'all 0.15s ease',
                      }}
                    >
                      <span>{l.titleVi || l.title}</span>
                      {l.isReady ? (
                        <CheckCircle2 size={14} color="#10b981" />
                      ) : (
                        <span style={{ fontSize: '0.72rem', color: 'var(--text-dim)' }}>
                          ({l.totalQuestions})
                        </span>
                      )}
                    </button>
                  );
                })}

                {currentTopic && (
                  <button
                    type="button"
                    onClick={() => setShowNewLessonModal(true)}
                    className="btn btn-secondary btn-sm"
                    style={{ borderRadius: '99px', padding: '5px 12px', fontSize: '0.78rem' }}
                  >
                    <Plus size={13} />
                    <span>Thêm bài</span>
                  </button>
                )}
              </div>

              {currentLesson && (
                <div
                  style={{
                    padding: '5px 12px',
                    borderRadius: '99px',
                    fontSize: '0.78rem',
                    fontWeight: 800,
                    background: readyTypeCount === 4 ? '#ecfdf5' : '#fffbeb',
                    color: readyTypeCount === 4 ? '#047857' : '#b45309',
                    border: `1px solid ${readyTypeCount === 4 ? '#a7f3d0' : '#fde68a'}`,
                    whiteSpace: 'nowrap',
                  }}
                >
                  {readyTypeCount === 4
                    ? '✓ Đủ 8/8 câu Thi vượt'
                    : `Tiến độ: ${totalCompletedCount}/8 câu (${readyTypeCount}/4 dạng)`}
                </div>
              )}
            </div>
          </div>

          {!currentLesson ? (
            <div className="card" style={{ padding: '48px', textAlign: 'center', color: 'var(--text-muted)' }}>
              Chủ đề này chưa có bài học lộ trình. Bấm <strong>+ Thêm bài</strong> ở thanh trên để bắt đầu soạn.
            </div>
          ) : (
            <>
              {/* 3. 4 THẺ CHỌN DẠNG BÀI TƯƠNG TÁC (CHỈ MỞ 1 DẠNG TẠI 1 THỜI ĐIỂM -> KHÔNG RỐI MẮT) */}
              <div
                style={{
                  display: 'grid',
                  gridTemplateColumns: 'repeat(4, minmax(0, 1fr))',
                  gap: '12px',
                }}
              >
                {CHALLENGE_TYPES.map((type, idx) => {
                  const Icon = type.icon;
                  const list = questionsByType[type.id] || [];
                  const completed = list.filter(isQuestionComplete).length;
                  const isDone = completed >= TARGET_PER_TYPE;
                  const isActive = type.id === activeTypeId;
                  const progressPct = Math.min(100, Math.round((completed / TARGET_PER_TYPE) * 100));

                  return (
                    <button
                      key={type.id}
                      type="button"
                      onClick={() => setActiveTypeId(type.id)}
                      style={{
                        textAlign: 'left',
                        padding: '14px 16px',
                        borderRadius: '16px',
                        cursor: 'pointer',
                        background: isActive ? '#fff' : '#fafbfc',
                        border: isActive
                          ? `2px solid ${type.color}`
                          : '1.5px solid var(--border)',
                        boxShadow: isActive
                          ? `0 6px 18px ${type.color}1f`
                          : 'none',
                        transition: 'all 0.16s ease',
                        display: 'flex',
                        flexDirection: 'column',
                        gap: '10px',
                      }}
                    >
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <div
                          style={{
                            width: '34px',
                            height: '34px',
                            borderRadius: '10px',
                            background: type.softBg,
                            color: type.color,
                            display: 'flex',
                            alignItems: 'center',
                            justifyContent: 'center',
                          }}
                        >
                          <Icon size={18} />
                        </div>

                        <span
                          style={{
                            padding: '3px 9px',
                            borderRadius: '99px',
                            fontSize: '0.74rem',
                            fontWeight: 800,
                            background: isDone ? '#ecfdf5' : '#f1f5f9',
                            color: isDone ? '#059669' : '#64748b',
                            display: 'inline-flex',
                            alignItems: 'center',
                            gap: '4px',
                          }}
                        >
                          {isDone && <Check size={12} />}
                          {completed}/{TARGET_PER_TYPE} câu
                        </span>
                      </div>

                      <div>
                        <div style={{ fontSize: '0.72rem', fontWeight: 700, color: 'var(--text-dim)', marginBottom: '2px' }}>
                          Dạng {idx + 1}
                        </div>
                        <div
                          style={{
                            fontSize: '0.93rem',
                            fontWeight: 800,
                            color: isActive ? type.color : 'var(--text-main)',
                          }}
                        >
                          {type.shortLabel}
                        </div>
                      </div>

                      {/* Thanh tiến độ mini */}
                      <div
                        style={{
                          height: '5px',
                          borderRadius: '99px',
                          background: '#e2e8f0',
                          overflow: 'hidden',
                        }}
                      >
                        <div
                          style={{
                            height: '100%',
                            width: `${progressPct}%`,
                            background: isDone ? '#10b981' : type.color,
                            borderRadius: '99px',
                            transition: 'width 0.2s ease',
                          }}
                        />
                      </div>
                    </button>
                  );
                })}
              </div>

              {/* 4. KHÔNG GIAN SOẠN THẢO TẬP TRUNG CHO DẠNG ĐANG CHỌN */}
              <div
                className="card"
                style={{
                  padding: '22px 24px',
                  borderRadius: '18px',
                  border: `1.5px solid ${activeTypeMeta.border}`,
                }}
              >
                {/* Header của vùng soạn */}
                <div
                  style={{
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    flexWrap: 'wrap',
                    gap: '12px',
                    paddingBottom: '16px',
                    marginBottom: '18px',
                    borderBottom: '1px solid var(--border)',
                  }}
                >
                  <div>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                      <span
                        style={{
                          padding: '3px 10px',
                          borderRadius: '99px',
                          fontSize: '0.75rem',
                          fontWeight: 800,
                          background: activeTypeMeta.softBg,
                          color: activeTypeMeta.color,
                        }}
                      >
                        Dạng {activeTypeIndex + 1}/4
                      </span>
                      <h2 style={{ margin: 0, fontSize: '1.15rem', fontWeight: 800, color: 'var(--text-main)' }}>
                        {activeTypeMeta.label}
                      </h2>
                    </div>
                    <p style={{ margin: '5px 0 0', fontSize: '0.84rem', color: 'var(--text-muted)' }}>
                      {activeTypeMeta.guide}
                    </p>
                  </div>

                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flexWrap: 'wrap' }}>
                    {importCandidates.length > 0 && (
                      <button
                        type="button"
                        onClick={() => setShowImportModal(true)}
                        className="btn btn-secondary btn-sm"
                        style={{ borderRadius: '10px', fontWeight: 700, color: '#6d28d9' }}
                      >
                        <Sparkles size={14} />
                        <span>Lấy từ bài luyện tập ({importCandidates.length})</span>
                      </button>
                    )}

                    {activeQuestions.length < TARGET_PER_TYPE && (
                      <button
                        type="button"
                        onClick={() => handleEnsureTwoSlots(activeTypeId)}
                        className="btn btn-secondary btn-sm"
                        style={{ borderRadius: '10px', fontWeight: 700 }}
                      >
                        <Wand2 size={14} />
                        <span>Tạo sẵn {TARGET_PER_TYPE} khung câu</span>
                      </button>
                    )}

                    <button
                      type="button"
                      onClick={() => handleAddQuestion(activeTypeId)}
                      className="btn btn-primary btn-sm"
                      style={{
                        borderRadius: '10px',
                        fontWeight: 700,
                        background: activeTypeMeta.color,
                        borderColor: activeTypeMeta.color,
                      }}
                    >
                      <Plus size={15} />
                      <span>Thêm câu</span>
                    </button>
                  </div>
                </div>

                {/* Danh sách câu hỏi của dạng hiện tại (thường chỉ 2 câu -> cực kỳ thoáng và dễ nhìn) */}
                {activeQuestions.length === 0 ? (
                  <div
                    style={{
                      padding: '44px 20px',
                      textAlign: 'center',
                      borderRadius: '16px',
                      border: '2px dashed var(--border)',
                      background: '#fafbfc',
                    }}
                  >
                    <div style={{ fontSize: '0.95rem', fontWeight: 700, color: 'var(--text-main)', marginBottom: '6px' }}>
                      Chưa có câu hỏi nào cho mục {activeTypeMeta.label}
                    </div>
                    <p style={{ fontSize: '0.84rem', color: 'var(--text-muted)', marginBottom: '16px' }}>
                      Bấm nút bên dưới để tạo sẵn 2 khung câu hỏi trống hoặc lấy nhanh từ bài luyện tập.
                    </p>
                    <div style={{ display: 'flex', justifyContent: 'center', gap: '10px', flexWrap: 'wrap' }}>
                      <button
                        type="button"
                        onClick={() => handleEnsureTwoSlots(activeTypeId)}
                        className="btn btn-primary btn-sm"
                        style={{ background: activeTypeMeta.color, borderColor: activeTypeMeta.color }}
                      >
                        <Plus size={15} />
                        <span>Tạo sẵn 2 câu mẫu</span>
                      </button>
                      {importCandidates.length > 0 && (
                        <button
                          type="button"
                          onClick={() => setShowImportModal(true)}
                          className="btn btn-secondary btn-sm"
                        >
                          <Sparkles size={14} />
                          <span>Chọn từ bài luyện tập</span>
                        </button>
                      )}
                    </div>
                  </div>
                ) : (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
                    {activeQuestions.map((q, idx) => {
                      const complete = isQuestionComplete(q);
                      return (
                        <div
                          key={q.id}
                          style={{
                            padding: '18px 20px',
                            borderRadius: '16px',
                            background: '#fff',
                            border: `1.5px solid ${complete ? '#bbf7d0' : 'var(--border)'}`,
                            boxShadow: '0 2px 8px rgba(15, 23, 42, 0.03)',
                          }}
                        >
                          {/* Thanh tiêu đề từng câu */}
                          <div
                            style={{
                              display: 'flex',
                              justifyContent: 'space-between',
                              alignItems: 'center',
                              marginBottom: '14px',
                            }}
                          >
                            <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
                              <span
                                style={{
                                  width: '28px',
                                  height: '28px',
                                  borderRadius: '9px',
                                  background: activeTypeMeta.softBg,
                                  color: activeTypeMeta.color,
                                  fontWeight: 800,
                                  fontSize: '0.85rem',
                                  display: 'inline-flex',
                                  alignItems: 'center',
                                  justifyContent: 'center',
                                }}
                              >
                                {idx + 1}
                              </span>
                              <span style={{ fontWeight: 800, fontSize: '0.94rem', color: 'var(--text-main)' }}>
                                Câu {idx + 1}
                              </span>
                              <span
                                style={{
                                  padding: '2px 9px',
                                  borderRadius: '99px',
                                  fontSize: '0.73rem',
                                  fontWeight: 700,
                                  background: complete ? '#ecfdf5' : '#fef3c7',
                                  color: complete ? '#059669' : '#b45309',
                                }}
                              >
                                {complete ? '✓ Hoàn chỉnh' : 'Đang soạn'}
                              </span>
                            </div>

                            <button
                              type="button"
                              onClick={() => deleteQuestion(q.id)}
                              title="Xóa câu này"
                              style={{
                                border: '1px solid #fecaca',
                                background: '#fef2f2',
                                color: '#dc2626',
                                borderRadius: '8px',
                                padding: '5px 8px',
                                cursor: 'pointer',
                                display: 'inline-flex',
                                alignItems: 'center',
                                gap: '4px',
                                fontSize: '0.76rem',
                                fontWeight: 700,
                              }}
                            >
                              <Trash2 size={13} />
                              <span>Xóa</span>
                            </button>
                          </div>

                          {/* FORM THEO TỪNG DẠNG */}
                          {activeTypeId === 'listening_mcq' && (
                            <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
                              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
                                <div>
                                  <label className="form-label required">Câu hỏi tiếng Anh</label>
                                  <input
                                    className="form-control"
                                    value={q.prompt || ''}
                                    onChange={(e) => updateQuestion(q.id, { prompt: e.target.value })}
                                    placeholder="VD: How long is the Dragon Bridge?"
                                  />
                                </div>
                                <div>
                                  <label className="form-label">Nghĩa tiếng Việt (gợi ý)</label>
                                  <input
                                    className="form-control"
                                    value={q.promptVi || ''}
                                    onChange={(e) => updateQuestion(q.id, { promptVi: e.target.value })}
                                    placeholder="VD: Cầu Rồng dài bao nhiêu mét?"
                                  />
                                </div>
                              </div>

                              <div>
                                <label className="form-label required" style={{ marginBottom: '6px' }}>
                                  4 phương án A, B, C, D (tích chọn đáp án đúng)
                                </label>
                                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '10px' }}>
                                  {['A', 'B', 'C', 'D'].map((letter, optIdx) => {
                                    const isCorrect = Number(q.correctIndex) === optIdx;
                                    return (
                                      <div
                                        key={letter}
                                        onClick={() => updateQuestion(q.id, { correctIndex: optIdx })}
                                        style={{
                                          display: 'flex',
                                          alignItems: 'center',
                                          gap: '8px',
                                          padding: '8px 12px',
                                          borderRadius: '11px',
                                          background: isCorrect ? '#ecfdf5' : '#f8fafc',
                                          border: `1.5px solid ${isCorrect ? '#10b981' : 'var(--border)'}`,
                                          cursor: 'pointer',
                                        }}
                                      >
                                        <input
                                          type="radio"
                                          name={`mcq_correct_${q.id}`}
                                          checked={isCorrect}
                                          onChange={() => updateQuestion(q.id, { correctIndex: optIdx })}
                                          style={{ accentColor: '#10b981', cursor: 'pointer' }}
                                        />
                                        <strong style={{ fontSize: '0.84rem', color: isCorrect ? '#047857' : 'var(--text-main)' }}>
                                          {letter}.
                                        </strong>
                                        <input
                                          value={(q.options && q.options[optIdx]) || ''}
                                          onClick={(e) => e.stopPropagation()}
                                          onChange={(e) => updateMcqOption(q.id, optIdx, e.target.value)}
                                          placeholder={`Nhập đáp án ${letter}...`}
                                          style={{
                                            flex: 1,
                                            border: 'none',
                                            outline: 'none',
                                            background: 'transparent',
                                            fontSize: '0.88rem',
                                            color: 'var(--text-main)',
                                          }}
                                        />
                                      </div>
                                    );
                                  })}
                                </div>
                              </div>

                              <div>
                                <label className="form-label">Giải thích ngắn (tùy chọn)</label>
                                <input
                                  className="form-control"
                                  value={q.explanation || ''}
                                  onChange={(e) => updateQuestion(q.id, { explanation: e.target.value })}
                                  placeholder="VD: Cầu Rồng dài 666 mét và có hình dáng con rồng thép."
                                />
                              </div>
                            </div>
                          )}

                          {activeTypeId === 'listening_fill_blank' && (
                            <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
                              <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr', gap: '12px' }}>
                                <div>
                                  <label className="form-label required">Câu tiếng Anh (dùng ___ cho chỗ trống)</label>
                                  <input
                                    className="form-control"
                                    value={q.prompt || ''}
                                    onChange={(e) => updateQuestion(q.id, { prompt: e.target.value })}
                                    placeholder="VD: The Dragon Bridge is 666 ___ long."
                                  />
                                </div>
                                <div>
                                  <label className="form-label">Nghĩa tiếng Việt</label>
                                  <input
                                    className="form-control"
                                    value={q.promptVi || ''}
                                    onChange={(e) => updateQuestion(q.id, { promptVi: e.target.value })}
                                    placeholder="VD: Cầu Rồng dài 666 mét."
                                  />
                                </div>
                              </div>

                              {/* Công cụ chạm từ để đục lỗ nhanh */}
                              {String(q.prompt || '').trim().length > 0 && (
                                <div
                                  style={{
                                    padding: '10px 12px',
                                    borderRadius: '11px',
                                    background: '#f0fdfa',
                                    border: '1px solid #ccfbf1',
                                  }}
                                >
                                  <div style={{ fontSize: '0.74rem', fontWeight: 700, color: '#0f766e', marginBottom: '6px' }}>
                                    Chạm nhanh vào một từ để chuyển thành chỗ trống ___ :
                                  </div>
                                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px' }}>
                                    {String(q.prompt || '')
                                      .trim()
                                      .split(/\s+/)
                                      .filter(Boolean)
                                      .map((token, wIdx) => {
                                        const isBlank = token.includes('___');
                                        return (
                                          <button
                                            key={`${wIdx}_${token}`}
                                            type="button"
                                            onClick={() => handleQuickBlankWord(q, wIdx)}
                                            disabled={isBlank}
                                            style={{
                                              padding: '4px 10px',
                                              borderRadius: '8px',
                                              fontSize: '0.8rem',
                                              fontWeight: 700,
                                              cursor: isBlank ? 'default' : 'pointer',
                                              border: isBlank ? '1.5px dashed #0d9488' : '1px solid #99f6e4',
                                              background: isBlank ? '#ccfbf1' : '#fff',
                                              color: '#0f766e',
                                            }}
                                          >
                                            {token}
                                          </button>
                                        );
                                      })}
                                  </div>
                                </div>
                              )}

                              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
                                <div>
                                  <label className="form-label required">Từ cần điền (Đáp án chuẩn)</label>
                                  <input
                                    className="form-control"
                                    value={q.answer || ''}
                                    onChange={(e) => updateQuestion(q.id, { answer: e.target.value })}
                                    placeholder="VD: meters"
                                  />
                                </div>
                                <div>
                                  <label className="form-label">Biến thể chấp nhận (cách nhau dấu phẩy)</label>
                                  <input
                                    className="form-control"
                                    value={
                                      Array.isArray(q.acceptedVariants)
                                        ? q.acceptedVariants.join(', ')
                                        : q.acceptedVariants || ''
                                    }
                                    onChange={(e) =>
                                      updateQuestion(q.id, {
                                        acceptedVariants: e.target.value
                                          .split(',')
                                          .map((v) => v.trim())
                                          .filter(Boolean),
                                      })
                                    }
                                    placeholder="VD: metres, m"
                                  />
                                </div>
                              </div>
                            </div>
                          )}

                          {activeTypeId === 'listening_word_order' && (
                            <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
                              <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr', gap: '12px' }}>
                                <div>
                                  <label className="form-label required">Câu tiếng Anh đúng thứ tự</label>
                                  <input
                                    className="form-control"
                                    value={q.sentence || ''}
                                    onChange={(e) => updateQuestion(q.id, { sentence: e.target.value })}
                                    placeholder="VD: The Dragon Bridge crosses the Han River."
                                  />
                                </div>
                                <div>
                                  <label className="form-label">Bản dịch tiếng Việt</label>
                                  <input
                                    className="form-control"
                                    value={q.translation || ''}
                                    onChange={(e) => updateQuestion(q.id, { translation: e.target.value })}
                                    placeholder="VD: Cầu Rồng bắc qua sông Hàn."
                                  />
                                </div>
                              </div>

                              {/* Xem trước các ô từ sẽ tách */}
                              <div
                                style={{
                                  padding: '10px 12px',
                                  borderRadius: '11px',
                                  background: '#f5f3ff',
                                  border: '1px solid #ede9fe',
                                }}
                              >
                                <div style={{ fontSize: '0.74rem', fontWeight: 700, color: '#6d28d9', marginBottom: '6px' }}>
                                  Xem trước các ô từ sinh viên sẽ sắp xếp ({String(q.sentence || '').trim().split(/\s+/).filter(Boolean).length} từ):
                                </div>
                                <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px' }}>
                                  {String(q.sentence || '').trim() ? (
                                    String(q.sentence || '')
                                      .trim()
                                      .split(/\s+/)
                                      .filter(Boolean)
                                      .map((w, wIdx) => (
                                        <span
                                          key={`${wIdx}_${w}`}
                                          style={{
                                            padding: '4px 10px',
                                            borderRadius: '8px',
                                            background: '#fff',
                                            border: '1px solid #ddd6fe',
                                            fontSize: '0.82rem',
                                            fontWeight: 700,
                                            color: '#4c1d95',
                                          }}
                                        >
                                          {w}
                                        </span>
                                      ))
                                  ) : (
                                    <span style={{ fontSize: '0.8rem', color: 'var(--text-dim)', fontStyle: 'italic' }}>
                                      Nhập câu tiếng Anh ở trên để xem các ô từ...
                                    </span>
                                  )}
                                </div>
                              </div>
                            </div>
                          )}

                          {activeTypeId === 'speaking_shadowing' && (() => {
                            const wc = String(q.text || '').trim().split(/\s+/).filter(Boolean).length;
                            const passWords = Math.ceil(wc * 0.65);
                            return (
                              <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
                                <div style={{ display: 'grid', gridTemplateColumns: '1.2fr 1fr', gap: '12px' }}>
                                  <div>
                                    <label className="form-label required">Câu tiếng Anh mẫu (Shadowing)</label>
                                    <input
                                      className="form-control"
                                      value={q.text || ''}
                                      onChange={(e) => updateQuestion(q.id, { text: e.target.value })}
                                      placeholder="VD: The Dragon Bridge looks like a golden steel dragon."
                                    />
                                  </div>
                                  <div>
                                    <label className="form-label">Nghĩa tiếng Việt</label>
                                    <input
                                      className="form-control"
                                      value={q.textVi || ''}
                                      onChange={(e) => updateQuestion(q.id, { textVi: e.target.value })}
                                      placeholder="VD: Cầu Rồng trông giống như một con rồng thép màu vàng."
                                    />
                                  </div>
                                </div>

                                <div style={{ display: 'flex', alignItems: 'center', gap: '12px', flexWrap: 'wrap' }}>
                                  <div style={{ flex: 1, minWidth: '240px' }}>
                                    <label className="form-label">Gợi ý phát âm / nhấn trọng âm (tùy chọn)</label>
                                    <input
                                      className="form-control"
                                      value={q.hint || ''}
                                      onChange={(e) => updateQuestion(q.id, { hint: e.target.value })}
                                      placeholder="VD: Nhấn rõ cụm golden steel dragon"
                                    />
                                  </div>
                                  {wc > 0 && (
                                    <div
                                      style={{
                                        marginTop: '20px',
                                        padding: '7px 12px',
                                        borderRadius: '10px',
                                        background: '#fdf2f8',
                                        color: '#be185d',
                                        fontSize: '0.78rem',
                                        fontWeight: 700,
                                        whiteSpace: 'nowrap',
                                      }}
                                    >
                                      {wc} từ · khớp ≥ {passWords} từ đạt chuẩn
                                    </div>
                                  )}
                                </div>
                              </div>
                            );
                          })()}
                        </div>
                      );
                    })}
                  </div>
                )}

                {/* Thanh điều hướng chuyển dạng mượt mà ở cuối vùng soạn */}
                <div
                  style={{
                    marginTop: '20px',
                    paddingTop: '16px',
                    borderTop: '1px solid var(--border)',
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    gap: '10px',
                  }}
                >
                  <button
                    type="button"
                    className="btn btn-secondary btn-sm"
                    disabled={activeTypeIndex === 0}
                    onClick={() => setActiveTypeId(CHALLENGE_TYPES[activeTypeIndex - 1].id)}
                  >
                    <ArrowLeft size={15} />
                    <span>
                      {activeTypeIndex > 0 ? CHALLENGE_TYPES[activeTypeIndex - 1].shortLabel : 'Dạng trước'}
                    </span>
                  </button>

                  <div style={{ display: 'flex', gap: '10px' }}>
                    {activeTypeIndex < CHALLENGE_TYPES.length - 1 ? (
                      <button
                        type="button"
                        className="btn btn-secondary btn-sm"
                        onClick={() => setActiveTypeId(CHALLENGE_TYPES[activeTypeIndex + 1].id)}
                        style={{ fontWeight: 700 }}
                      >
                        <span>Tiếp theo: {CHALLENGE_TYPES[activeTypeIndex + 1].shortLabel}</span>
                        <ArrowRight size={15} />
                      </button>
                    ) : null}

                    <button
                      type="button"
                      className="btn btn-primary btn-sm"
                      onClick={handleSaveBank}
                      disabled={saving}
                      style={{ fontWeight: 700, padding: '8px 16px' }}
                    >
                      <Save size={15} />
                      <span>{saving ? 'Đang lưu...' : 'Lưu ngân hàng'}</span>
                    </button>
                  </div>
                </div>
              </div>
            </>
          )}
        </>
      )}

      {/* MODAL CHỌN NHANH CÂU HỎI TỪ BÀI LUYỆN TẬP */}
      <Modal
        isOpen={showImportModal}
        onClose={() => setShowImportModal(false)}
        title={`Lấy nhanh câu hỏi · ${activeTypeMeta.label}`}
        maxWidth="640px"
      >
        {importCandidates.length === 0 ? (
          <div style={{ padding: '24px', textAlign: 'center', color: 'var(--text-muted)' }}>
            Chưa có bài luyện tập cùng dạng trong chủ đề này.
          </div>
        ) : (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '10px', maxHeight: '420px', overflowY: 'auto' }}>
            {importCandidates.map((cand, idx) => (
              <div
                key={idx}
                style={{
                  padding: '12px 14px',
                  borderRadius: '12px',
                  border: '1px solid var(--border)',
                  display: 'flex',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                  gap: '12px',
                  background: '#fff',
                }}
              >
                <div style={{ minWidth: 0 }}>
                  <div style={{ fontSize: '0.73rem', fontWeight: 700, color: 'var(--primary)', marginBottom: '2px' }}>
                    {cand.sourceTitle}
                  </div>
                  <div style={{ fontSize: '0.88rem', fontWeight: 700, color: 'var(--text-main)' }}>
                    {cand.preview}
                  </div>
                  {cand.subPreview && (
                    <div style={{ fontSize: '0.78rem', color: 'var(--text-muted)', marginTop: '2px' }}>
                      {cand.subPreview}
                    </div>
                  )}
                </div>
                <button
                  type="button"
                  onClick={() => handleImportCandidate(cand)}
                  className="btn btn-primary btn-sm"
                  style={{ flexShrink: 0 }}
                >
                  <Plus size={14} />
                  <span>Chọn</span>
                </button>
              </div>
            ))}
          </div>
        )}
      </Modal>

      {/* MODAL THÊM BÀI HỌC LỘ TRÌNH */}
      <Modal
        isOpen={showNewLessonModal}
        onClose={() => setShowNewLessonModal(false)}
        title={`Thêm bài học lộ trình · ${currentTopic?.title || ''}`}
      >
        <form onSubmit={handleCreateLesson} style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
          <div>
            <label className="form-label required">Tên bài học (Tiếng Việt)</label>
            <input
              className="form-control"
              value={newLessonForm.titleVi}
              onChange={(e) => setNewLessonForm((p) => ({ ...p, titleVi: e.target.value }))}
              placeholder="Ví dụ: Bài 4 · Lịch sử & Văn hóa"
              required
            />
          </div>
          <div>
            <label className="form-label required">Tên bài học (Tiếng Anh)</label>
            <input
              className="form-control"
              value={newLessonForm.title}
              onChange={(e) => setNewLessonForm((p) => ({ ...p, title: e.target.value }))}
              placeholder="Ví dụ: History & Cultural Meaning"
              required
            />
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
            <div>
              <label className="form-label">Mức độ</label>
              <select
                className="form-control"
                value={newLessonForm.difficultyLabel}
                onChange={(e) => setNewLessonForm((p) => ({ ...p, difficultyLabel: e.target.value }))}
              >
                <option value="Dễ">Dễ</option>
                <option value="Trung bình">Trung bình</option>
                <option value="Vận dụng">Vận dụng</option>
              </select>
            </div>
            <div>
              <label className="form-label">CEFR</label>
              <select
                className="form-control"
                value={newLessonForm.cefrLevel}
                onChange={(e) => setNewLessonForm((p) => ({ ...p, cefrLevel: e.target.value }))}
              >
                <option value="A1">A1</option>
                <option value="A1+">A1+</option>
                <option value="A2">A2</option>
                <option value="B1">B1</option>
              </select>
            </div>
          </div>
          <div>
            <label className="form-label">Mô tả ngắn</label>
            <textarea
              className="form-control"
              rows={3}
              value={newLessonForm.description}
              onChange={(e) => setNewLessonForm((p) => ({ ...p, description: e.target.value }))}
              placeholder="Mục tiêu nội dung của bài học này..."
            />
          </div>
          <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '8px', marginTop: '6px' }}>
            <button type="button" className="btn btn-secondary" onClick={() => setShowNewLessonModal(false)}>
              Hủy
            </button>
            <button type="submit" className="btn btn-primary" disabled={creatingLesson}>
              {creatingLesson ? 'Đang tạo...' : 'Tạo bài học'}
            </button>
          </div>
        </form>
      </Modal>
    </div>
  );
}
