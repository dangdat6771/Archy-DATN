import React, { useState, useEffect } from 'react';
import {
  Sparkles,
  Bot,
  Activity,
  Cpu,
  Mic,
  Settings,
  BookOpen,
  CheckCircle2,
  AlertTriangle,
  RefreshCw,
  Zap,
  HelpCircle,
  FileCheck2,
  Send,
  Layers,
  ArrowRight,
  ShieldCheck,
  Search,
  BookText,
  Volume2,
  Lightbulb,
  Clock,
  Check,
  X,
  PlusCircle,
  Sliders,
  FolderOpen,
  FileSpreadsheet,
  ListFilter,
  Eye,
} from 'lucide-react';
import { api } from '../core/api/client';

export default function AiServicesPage() {
  const [activeTab, setActiveTab] = useState('overview'); // overview | studio | sandbox | dictionary
  const [statusLoading, setStatusLoading] = useState(false);
  const [aiStatus, setAiStatus] = useState(null);
  const [errorMessage, setErrorMessage] = useState(null);
  const [successMessage, setSuccessMessage] = useState(null);

  // Content from system: topics & lessons
  const [systemTopics, setSystemTopics] = useState([]);
  const [systemExercises, setSystemExercises] = useState([]);
  const [contentLoading, setContentLoading] = useState(false);

  // Fetch AI Status
  async function fetchStatus() {
    setStatusLoading(true);
    setErrorMessage(null);
    try {
      const res = await api.get('/admin/ai/status');
      if (res?.data) {
        setAiStatus(res.data);
      }
    } catch (err) {
      setErrorMessage(err.message || 'Không thể kiểm tra trạng thái AI');
    } finally {
      setStatusLoading(false);
    }
  }

  // Fetch all system topics & lessons
  async function fetchSystemContent() {
    setContentLoading(true);
    try {
      const res = await api.get('/admin/ai/content');
      if (res?.data) {
        setSystemTopics(res.data.topics || []);
        setSystemExercises(res.data.exercises || []);
      }
    } catch {
      // Fallback: fetch topics directly
      try {
        const resTopics = await api.get('/admin/topics?limit=50');
        if (resTopics?.data?.topics) {
          setSystemTopics(resTopics.data.topics);
        }
      } catch {
        // Non-blocking
      }
    } finally {
      setContentLoading(false);
    }
  }

  useEffect(() => {
    fetchStatus();
    fetchSystemContent();
  }, []);

  function showToast(msg) {
    setSuccessMessage(msg);
    setTimeout(() => setSuccessMessage(null), 3500);
  }

  // Toggle AI features
  async function handleToggleFeature(featureKey, currentValue) {
    if (!aiStatus) return;
    try {
      const newFeatures = {
        ...aiStatus.features,
        [featureKey]: !currentValue,
      };
      const res = await api.put('/admin/ai/settings', {
        features: newFeatures,
      });
      if (res?.data) {
        setAiStatus((prev) => ({
          ...prev,
          features: res.data.features,
        }));
        showToast('Đã cập nhật trạng thái tính năng AI!');
      }
    } catch (err) {
      setErrorMessage(err.message || 'Không thể lưu cài đặt');
    }
  }

  // ==================== TAB 2: STUDIO STATE ====================
  const [studioTopicId, setStudioTopicId] = useState('');
  const [studioSourceLessonId, setStudioSourceLessonId] = useState('');
  const [studioType, setStudioType] = useState('listening_mcq');
  const [studioLevel, setStudioLevel] = useState('A1');
  const [studioCount, setStudioCount] = useState(3);
  const [studioNote, setStudioNote] = useState('');
  const [studioGenerating, setStudioGenerating] = useState(false);
  const [studioDraft, setStudioDraft] = useState(null);
  const [savingDraft, setSavingDraft] = useState(false);

  // Filter lessons belonging to the selected topic in Studio
  const studioTopicLessons = systemExercises.filter((ex) => {
    const topicRef = ex.topicId?.id || ex.topicId;
    return String(topicRef) === String(studioTopicId);
  });

  // Automatically update CEFR level when topic changes
  function handleStudioTopicChange(e) {
    const tId = e.target.value;
    setStudioTopicId(tId);
    setStudioSourceLessonId(''); // Reset source lesson
    const selected = systemTopics.find((t) => t.id === tId);
    if (selected && selected.cefrLevel) {
      setStudioLevel(selected.cefrLevel);
    }
  }

  // Source lesson selected in studio
  const selectedStudioLesson = systemExercises.find((ex) => (ex.id) === studioSourceLessonId);

  async function handleGenerateDraft(e) {
    e.preventDefault();
    const selectedTopic = systemTopics.find((t) => t.id === studioTopicId);
    const topicTitle = selectedTopic ? selectedTopic.title : 'General Communication';

    setStudioGenerating(true);
    setStudioDraft(null);
    setErrorMessage(null);

    try {
      const res = await api.post('/admin/ai/generate-draft', {
        topicTitle,
        topicLevel: studioLevel,
        exerciseType: studioType,
        count: studioCount,
        extraNote: studioNote,
        sourceLessonTitle: selectedStudioLesson?.title || '',
        sourceLessonTranscript: selectedStudioLesson?.transcriptEn || selectedStudioLesson?.transcript || '',
      });

      if (res?.data) {
        setStudioDraft(res.data);
        showToast('AI đã hoàn tất bản nháp bài học! Bạn có thể xem trước và lưu vào hệ thống.');
      }
    } catch (err) {
      setErrorMessage(err.message || 'Lỗi khi tạo bản nháp với AI');
    } finally {
      setStudioGenerating(false);
    }
  }

  async function handleSaveDraftToExercises() {
    if (!studioDraft || !studioTopicId) {
      setErrorMessage('Vui lòng chọn một chủ đề để lưu bài tập');
      return;
    }

    setSavingDraft(true);
    try {
      await api.post('/admin/ai/save-draft', {
        topicId: studioTopicId,
        draftPayload: studioDraft,
      });
      showToast('Đã lưu bài học vào hệ thống ở trạng thái Bản nháp (draft)! Bạn có thể duyệt ở trang Quản lý bài học.');
      setStudioDraft(null);
      fetchSystemContent(); // Refresh system content
    } catch (err) {
      setErrorMessage(err.message || 'Lỗi lưu bài học bản nháp');
    } finally {
      setSavingDraft(false);
    }
  }

  // ==================== TAB 3: SANDBOX STATE ====================
  const [sandboxSelectedLessonId, setSandboxSelectedLessonId] = useState('');
  const [sandboxRefText, setSandboxRefText] = useState('Hello, I am a first-year student and I am excited to learn English.');
  const [sandboxStudentText, setSandboxStudentText] = useState('Hello, I am first year student and I excite to learn English.');
  const [sandboxContext, setSandboxContext] = useState('Giới thiệu bản thân và chào hỏi đầu khóa học');
  const [sandboxTesting, setSandboxTesting] = useState(false);
  const [sandboxResult, setSandboxResult] = useState(null);

  // When a lesson is picked in Sandbox, auto-populate referenceText and context
  function handleSandboxLessonPick(e) {
    const lessonId = e.target.value;
    setSandboxSelectedLessonId(lessonId);
    if (!lessonId) return;

    const lesson = systemExercises.find((l) => (l.id) === lessonId);
    if (lesson) {
      // Find candidate reference sentence
      const targetText =
        lesson.speaking?.targetText ||
        lesson.speaking?.sentences?.[0]?.text ||
        lesson.speakingDetails?.referenceText ||
        (lesson.transcriptEn ? lesson.transcriptEn.split(/(?<=[.!?])\s+/)[0] : '') ||
        lesson.title;

      const topicObj = systemTopics.find((t) => t.id === (lesson.topicId?.id || lesson.topicId));

      setSandboxRefText(targetText);
      setSandboxContext(
        `Bài học: "${lesson.title}" thuộc Chủ đề: "${topicObj?.title || 'Chủ đề học tập'}"`
      );
      setSandboxStudentText(''); // Reset student test
      setSandboxResult(null);
    }
  }

  async function handleTestSpeaking(e) {
    e.preventDefault();
    setSandboxTesting(true);
    setSandboxResult(null);
    setErrorMessage(null);

    const activeLesson = systemExercises.find((l) => (l.id) === sandboxSelectedLessonId);
    const activeTopic = activeLesson
      ? systemTopics.find((t) => t.id === (activeLesson.topicId?.id || activeLesson.topicId))
      : null;

    try {
      const res = await api.post('/admin/ai/test-speaking', {
        referenceText: sandboxRefText,
        studentTranscript: sandboxStudentText,
        context: sandboxContext,
        topicTitle: activeTopic?.title || '',
        lessonTitle: activeLesson?.title || '',
      });
      if (res?.data) {
        setSandboxResult(res.data);
      }
    } catch (err) {
      setErrorMessage(err.message || 'Lỗi kiểm thử đánh giá AI');
    } finally {
      setSandboxTesting(false);
    }
  }

  // ==================== TAB 4: VOCABULARY & DICTIONARY STATE ====================
  const [dictTopicId, setDictTopicId] = useState('');
  const [dictLessonId, setDictLessonId] = useState('');
  const [dictTerm, setDictTerm] = useState('');
  const [dictContext, setDictContext] = useState('');
  const [dictLoading, setDictLoading] = useState(false);
  const [dictResult, setDictResult] = useState(null);

  // Lesson core vocabulary extraction state
  const [extractingVocab, setExtractingVocab] = useState(false);
  const [extractedVocabList, setExtractedVocabList] = useState(null);

  // Lessons belonging to chosen topic in dictionary
  const dictTopicLessons = systemExercises.filter((ex) => {
    const topicRef = ex.topicId?.id || ex.topicId;
    return String(topicRef) === String(dictTopicId);
  });

  // Selected lesson in dictionary
  const selectedDictLesson = systemExercises.find((ex) => (ex.id) === dictLessonId);

  // When lesson is selected in dictionary, auto-populate context from its transcript
  function handleDictLessonChange(e) {
    const lId = e.target.value;
    setDictLessonId(lId);
    setExtractedVocabList(null);
    setDictResult(null);

    const lesson = systemExercises.find((l) => (l.id) === lId);
    if (lesson) {
      const transcript = lesson.transcriptEn || lesson.transcript || '';
      setDictContext(transcript);
    } else {
      setDictContext('');
    }
  }

  // Lookup single word in context
  async function handleLookupTerm(e) {
    e.preventDefault();
    if (!dictTerm.trim()) return;

    setDictLoading(true);
    setDictResult(null);
    setErrorMessage(null);

    const curTopic = systemTopics.find((t) => t.id === dictTopicId);

    try {
      const res = await api.post('/admin/ai/lookup-term', {
        term: dictTerm,
        contextSentence: dictContext,
        topicTitle: curTopic?.title || '',
        lessonTitle: selectedDictLesson?.title || '',
      });
      if (res?.data) {
        setDictResult(res.data);
      }
    } catch (err) {
      setErrorMessage(err.message || 'Lỗi tra cứu từ điển');
    } finally {
      setDictLoading(false);
    }
  }

  // Extract core vocabulary from the current lesson's transcript
  async function handleExtractLessonVocab() {
    if (!selectedDictLesson) {
      setErrorMessage('Vui lòng chọn một bài học có trong hệ thống để trích xuất từ vựng');
      return;
    }

    const transcript = selectedDictLesson.transcriptEn || selectedDictLesson.transcript;
    if (!transcript) {
      setErrorMessage(`Bài học "${selectedDictLesson.title}" chưa có transcript để trích xuất từ vựng.`);
      return;
    }

    setExtractingVocab(true);
    setExtractedVocabList(null);
    setErrorMessage(null);

    const curTopic = systemTopics.find((t) => t.id === dictTopicId);

    try {
      const res = await api.post('/admin/ai/extract-vocab', {
        lessonTitle: selectedDictLesson.title,
        topicTitle: curTopic?.title || '',
        transcript,
      });

      if (res?.data?.vocabularyList) {
        setExtractedVocabList(res.data.vocabularyList);
        showToast(`AI đã trích xuất thành công ${res.data.vocabularyList.length} từ vựng cốt lõi từ bài học!`);
      }
    } catch (err) {
      setErrorMessage(err.message || 'Lỗi trích xuất từ vựng từ bài học');
    } finally {
      setExtractingVocab(false);
    }
  }

  return (
    <div className="page-container" style={{ paddingBottom: '60px' }}>
      {/* Header Banner */}
      <div
        style={{
          background: 'linear-gradient(135deg, #1e1b4b 0%, #312e81 50%, #4338ca 100%)',
          color: 'white',
          borderRadius: '24px',
          padding: '32px 36px',
          marginBottom: '28px',
          boxShadow: '0 12px 32px rgba(67, 56, 202, 0.25)',
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          flexWrap: 'wrap',
          gap: '20px',
        }}
      >
        <div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '12px', marginBottom: '8px' }}>
            <div
              style={{
                width: '42px',
                height: '42px',
                borderRadius: '12px',
                background: 'rgba(255, 255, 255, 0.15)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                backdropFilter: 'blur(8px)',
              }}
            >
              <Sparkles size={24} color="#fef08a" />
            </div>
            <h1 style={{ fontSize: '1.75rem', fontWeight: 800, margin: 0, letterSpacing: '-0.5px' }}>
              Trung tâm Điều phối AI & Dịch vụ
            </h1>
            <span
              style={{
                background: 'rgba(254, 240, 138, 0.2)',
                color: '#fef08a',
                border: '1px solid rgba(254, 240, 138, 0.4)',
                padding: '4px 12px',
                borderRadius: '999px',
                fontSize: '0.75rem',
                fontWeight: 700,
                textTransform: 'uppercase',
                letterSpacing: '0.5px',
              }}
            >
              Liên kết Toàn bộ Học liệu
            </span>
          </div>
          <p style={{ margin: 0, opacity: 0.9, fontSize: '0.925rem', maxWidth: '680px', lineHeight: 1.5 }}>
            Tích hợp thông minh với <strong>toàn bộ {systemTopics.length} chủ đề</strong> và{' '}
            <strong>{systemExercises.length} bài học</strong> trong hệ thống. Hỗ trợ Quản trị viên sinh bài tập từ học
            liệu gốc, trích xuất từ vựng theo bài học và kiểm chứng đánh giá bài nói theo chuẩn sư phạm.
          </p>
        </div>

        <button
          onClick={() => {
            fetchStatus();
            fetchSystemContent();
          }}
          disabled={statusLoading || contentLoading}
          className="btn"
          style={{
            background: 'white',
            color: '#312e81',
            fontWeight: 700,
            padding: '12px 20px',
            borderRadius: '14px',
            boxShadow: '0 4px 14px rgba(0,0,0,0.15)',
            display: 'flex',
            alignItems: 'center',
            gap: '8px',
          }}
        >
          <RefreshCw size={18} className={statusLoading || contentLoading ? 'spin' : ''} />
          <span>Đồng bộ Dữ liệu AI</span>
        </button>
      </div>

      {/* Notifications */}
      {errorMessage && (
        <div
          style={{
            backgroundColor: 'var(--danger-light)',
            border: '1px solid var(--danger-border)',
            color: 'var(--danger)',
            padding: '14px 18px',
            borderRadius: '14px',
            marginBottom: '20px',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: '12px',
            fontWeight: 500,
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
            <AlertTriangle size={20} />
            <span>{errorMessage}</span>
          </div>
          <button
            onClick={() => setErrorMessage(null)}
            style={{ background: 'none', border: 'none', color: 'inherit', cursor: 'pointer' }}
          >
            <X size={18} />
          </button>
        </div>
      )}

      {successMessage && (
        <div
          style={{
            backgroundColor: 'var(--success-light)',
            border: '1px solid var(--success-border)',
            color: 'var(--success)',
            padding: '14px 18px',
            borderRadius: '14px',
            marginBottom: '20px',
            display: 'flex',
            alignItems: 'center',
            gap: '10px',
            fontWeight: 600,
          }}
        >
          <CheckCircle2 size={20} />
          <span>{successMessage}</span>
        </div>
      )}

      {/* Navigation Tabs */}
      <div
        style={{
          display: 'flex',
          gap: '8px',
          marginBottom: '24px',
          background: 'var(--bg-card)',
          padding: '6px',
          borderRadius: '16px',
          border: '1px solid var(--border-color)',
          width: 'fit-content',
          flexWrap: 'wrap',
        }}
      >
        <button
          onClick={() => setActiveTab('overview')}
          style={{
            padding: '10px 20px',
            borderRadius: '12px',
            border: 'none',
            cursor: 'pointer',
            fontSize: '0.9rem',
            fontWeight: 700,
            display: 'flex',
            alignItems: 'center',
            gap: '8px',
            transition: 'all 0.2s',
            background: activeTab === 'overview' ? 'var(--primary)' : 'transparent',
            color: activeTab === 'overview' ? 'white' : 'var(--text-muted)',
            boxShadow: activeTab === 'overview' ? '0 4px 12px rgba(79, 70, 229, 0.25)' : 'none',
          }}
        >
          <Activity size={18} />
          <span>Tổng quan & Kết nối</span>
        </button>

        <button
          onClick={() => setActiveTab('studio')}
          style={{
            padding: '10px 20px',
            borderRadius: '12px',
            border: 'none',
            cursor: 'pointer',
            fontSize: '0.9rem',
            fontWeight: 700,
            display: 'flex',
            alignItems: 'center',
            gap: '8px',
            transition: 'all 0.2s',
            background: activeTab === 'studio' ? 'var(--primary)' : 'transparent',
            color: activeTab === 'studio' ? 'white' : 'var(--text-muted)',
            boxShadow: activeTab === 'studio' ? '0 4px 12px rgba(79, 70, 229, 0.25)' : 'none',
          }}
        >
          <Sparkles size={18} />
          <span>Trợ lý Soạn bài học (AI Studio)</span>
        </button>

        <button
          onClick={() => setActiveTab('sandbox')}
          style={{
            padding: '10px 20px',
            borderRadius: '12px',
            border: 'none',
            cursor: 'pointer',
            fontSize: '0.9rem',
            fontWeight: 700,
            display: 'flex',
            alignItems: 'center',
            gap: '8px',
            transition: 'all 0.2s',
            background: activeTab === 'sandbox' ? 'var(--primary)' : 'transparent',
            color: activeTab === 'sandbox' ? 'white' : 'var(--text-muted)',
            boxShadow: activeTab === 'sandbox' ? '0 4px 12px rgba(79, 70, 229, 0.25)' : 'none',
          }}
        >
          <Mic size={18} />
          <span>Kiểm thử Đánh giá theo Bài học</span>
        </button>

        <button
          onClick={() => setActiveTab('dictionary')}
          style={{
            padding: '10px 20px',
            borderRadius: '12px',
            border: 'none',
            cursor: 'pointer',
            fontSize: '0.9rem',
            fontWeight: 700,
            display: 'flex',
            alignItems: 'center',
            gap: '8px',
            transition: 'all 0.2s',
            background: activeTab === 'dictionary' ? 'var(--primary)' : 'transparent',
            color: activeTab === 'dictionary' ? 'white' : 'var(--text-muted)',
            boxShadow: activeTab === 'dictionary' ? '0 4px 12px rgba(79, 70, 229, 0.25)' : 'none',
          }}
        >
          <BookText size={18} />
          <span>Từ vựng & Ngữ cảnh Bài học</span>
        </button>
      </div>

      {/* ========================================================================= */}
      {/* TAB 1: OVERVIEW & SYSTEM STATUS                                          */}
      {/* ========================================================================= */}
      {activeTab === 'overview' && (
        <div style={{ display: 'flex', flexDirection: 'column', gap: '24px' }}>
          {/* Status Cards Grid */}
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))', gap: '20px' }}>
            {/* Card 1: Google Gemini */}
            <div
              style={{
                background: 'var(--bg-card)',
                borderRadius: '20px',
                padding: '24px',
                border: '1px solid var(--border-color)',
                boxShadow: 'var(--shadow-sm)',
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: '16px' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
                  <div
                    style={{
                      width: '44px',
                      height: '44px',
                      borderRadius: '12px',
                      background: 'rgba(79, 70, 229, 0.1)',
                      color: 'var(--primary)',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                    }}
                  >
                    <Bot size={24} />
                  </div>
                  <div>
                    <h3 style={{ fontSize: '1.05rem', fontWeight: 800, margin: 0 }}>Google Gemini LLM</h3>
                    <span style={{ fontSize: '0.775rem', color: 'var(--text-dim)', fontWeight: 600 }}>
                      Mô hình AI đa phương thức
                    </span>
                  </div>
                </div>

                {aiStatus?.gemini?.connected ? (
                  <span
                    style={{
                      background: 'var(--success-light)',
                      color: 'var(--success)',
                      border: '1px solid var(--success-border)',
                      padding: '4px 10px',
                      borderRadius: '999px',
                      fontSize: '0.75rem',
                      fontWeight: 700,
                      display: 'flex',
                      alignItems: 'center',
                      gap: '6px',
                    }}
                  >
                    <span style={{ width: '6px', height: '6px', borderRadius: '50%', background: 'var(--success)' }} />
                    Sẵn sàng hoạt động
                  </span>
                ) : (
                  <span
                    style={{
                      background: 'var(--accent-amber-light)',
                      color: 'var(--accent-orange)',
                      border: '1px solid var(--accent-amber-border)',
                      padding: '4px 10px',
                      borderRadius: '999px',
                      fontSize: '0.75rem',
                      fontWeight: 700,
                    }}
                  >
                    {aiStatus?.gemini?.isConfigured ? 'Lỗi kết nối' : 'Chưa cấu hình API Key'}
                  </span>
                )}
              </div>

              <div style={{ display: 'flex', flexDirection: 'column', gap: '10px', fontSize: '0.85rem' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', borderBottom: '1px dashed var(--border-color)', paddingBottom: '8px' }}>
                  <span style={{ color: 'var(--text-muted)' }}>Mô hình đang dùng:</span>
                  <strong style={{ color: 'var(--primary)' }}>{aiStatus?.gemini?.model || 'gemini-2.5-flash'}</strong>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between', borderBottom: '1px dashed var(--border-color)', paddingBottom: '8px' }}>
                  <span style={{ color: 'var(--text-muted)' }}>Độ trễ phản hồi (Latency):</span>
                  <strong>{aiStatus?.gemini?.latencyMs ? `${aiStatus.gemini.latencyMs} ms` : 'Chưa kiểm tra'}</strong>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                  <span style={{ color: 'var(--text-muted)' }}>Trạng thái:</span>
                  <span style={{ fontWeight: 600, color: aiStatus?.gemini?.connected ? 'var(--success)' : 'var(--text-dim)' }}>
                    {aiStatus?.gemini?.message || 'Sẵn sàng xử lý'}
                  </span>
                </div>
              </div>
            </div>

            {/* Card 2: System Content Integration */}
            <div
              style={{
                background: 'var(--bg-card)',
                borderRadius: '20px',
                padding: '24px',
                border: '1px solid var(--border-color)',
                boxShadow: 'var(--shadow-sm)',
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: '16px' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
                  <div
                    style={{
                      width: '44px',
                      height: '44px',
                      borderRadius: '12px',
                      background: 'rgba(16, 185, 129, 0.1)',
                      color: 'var(--success)',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                    }}
                  >
                    <Layers size={24} />
                  </div>
                  <div>
                    <h3 style={{ fontSize: '1.05rem', fontWeight: 800, margin: 0 }}>Kho Dữ Liệu Học Liệu</h3>
                    <span style={{ fontSize: '0.775rem', color: 'var(--text-dim)', fontWeight: 600 }}>
                      Liên kết trực tiếp với Database
                    </span>
                  </div>
                </div>

                <span
                  style={{
                    background: 'var(--success-light)',
                    color: 'var(--success)',
                    border: '1px solid var(--success-border)',
                    padding: '4px 10px',
                    borderRadius: '999px',
                    fontSize: '0.75rem',
                    fontWeight: 700,
                  }}
                >
                  Đã kết nối
                </span>
              </div>

              <div style={{ display: 'flex', flexDirection: 'column', gap: '10px', fontSize: '0.85rem' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', borderBottom: '1px dashed var(--border-color)', paddingBottom: '8px' }}>
                  <span style={{ color: 'var(--text-muted)' }}>Tổng số chủ đề hiện có:</span>
                  <strong style={{ color: 'var(--primary)' }}>{systemTopics.length} Chủ đề</strong>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between', borderBottom: '1px dashed var(--border-color)', paddingBottom: '8px' }}>
                  <span style={{ color: 'var(--text-muted)' }}>Tổng số bài học & bài tập:</span>
                  <strong>{systemExercises.length} Bài học</strong>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                  <span style={{ color: 'var(--text-muted)' }}>Phạm vi áp dụng:</span>
                  <span style={{ color: 'var(--success)', fontWeight: 700 }}>Mọi chủ đề hệ thống có</span>
                </div>
              </div>
            </div>

            {/* Card 3: Speech to Text */}
            <div
              style={{
                background: 'var(--bg-card)',
                borderRadius: '20px',
                padding: '24px',
                border: '1px solid var(--border-color)',
                boxShadow: 'var(--shadow-sm)',
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: '16px' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
                  <div
                    style={{
                      width: '44px',
                      height: '44px',
                      borderRadius: '12px',
                      background: 'rgba(245, 158, 11, 0.1)',
                      color: 'var(--accent-orange)',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                    }}
                  >
                    <Mic size={24} />
                  </div>
                  <div>
                    <h3 style={{ fontSize: '1.05rem', fontWeight: 800, margin: 0 }}>Speech-to-Text (STT)</h3>
                    <span style={{ fontSize: '0.775rem', color: 'var(--text-dim)', fontWeight: 600 }}>
                      Nhận dạng âm thanh bài nói
                    </span>
                  </div>
                </div>

                <span
                  style={{
                    background: 'var(--success-light)',
                    color: 'var(--success)',
                    border: '1px solid var(--success-border)',
                    padding: '4px 10px',
                    borderRadius: '999px',
                    fontSize: '0.75rem',
                    fontWeight: 700,
                  }}
                >
                  Gemini Audio
                </span>
              </div>

              <div style={{ display: 'flex', flexDirection: 'column', gap: '10px', fontSize: '0.85rem' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', borderBottom: '1px dashed var(--border-color)', paddingBottom: '8px' }}>
                  <span style={{ color: 'var(--text-muted)' }}>Cơ chế xử lý:</span>
                  <strong>Multimodal Audio Recognition</strong>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between', borderBottom: '1px dashed var(--border-color)', paddingBottom: '8px' }}>
                  <span style={{ color: 'var(--text-muted)' }}>Định dạng audio:</span>
                  <span>webm, mp3, wav, m4a</span>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                  <span style={{ color: 'var(--text-muted)' }}>Hạn mức miễn phí:</span>
                  <span style={{ color: 'var(--success)', fontWeight: 700 }}>15 RPM / 1.500 RPD (0đ)</span>
                </div>
              </div>
            </div>
          </div>

          {/* Feature Toggles Section */}
          <div
            style={{
              background: 'var(--bg-card)',
              borderRadius: '24px',
              padding: '28px',
              border: '1px solid var(--border-color)',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '10px', marginBottom: '20px' }}>
              <Sliders size={22} color="var(--primary)" />
              <h3 style={{ fontSize: '1.15rem', fontWeight: 800, margin: 0 }}>
                Công tắc Bật / Tắt Tính năng AI Toàn Hệ Thống
              </h3>
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))', gap: '16px' }}>
              {[
                {
                  key: 'speakingEvaluation',
                  title: 'Đánh giá bài nói tự động',
                  desc: 'Phân tích transcript câu nói của sinh viên theo tiêu chí bài học, bắt lỗi ngữ pháp & từ vựng.',
                },
                {
                  key: 'contentDraftGenerator',
                  title: 'Trợ lý soạn bài học bản nháp',
                  desc: 'Cho phép Quản trị viên sinh nội dung bài học từ bất kỳ chủ đề hoặc bài học nguồn nào.',
                },
                {
                  key: 'dictionaryLookup',
                  title: 'Tra cứu & trích xuất từ vựng theo bài học',
                  desc: 'Tra cứu nghĩa từ vựng và tự động trích xuất các từ cốt lõi từ transcript bài học.',
                },
                {
                  key: 'nextRecommendation',
                  title: 'Gợi ý bài học thông minh',
                  desc: 'Đề xuất bài học tiếp theo dựa trên kết quả và lịch sử luyện tập thực tế.',
                },
              ].map((feat) => {
                const isEnabled = aiStatus?.features ? Boolean(aiStatus.features[feat.key]) : true;
                return (
                  <div
                    key={feat.key}
                    style={{
                      background: 'var(--bg-subtle)',
                      borderRadius: '16px',
                      padding: '18px 20px',
                      border: '1px solid var(--border-color)',
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      gap: '16px',
                    }}
                  >
                    <div>
                      <h4 style={{ margin: '0 0 4px', fontSize: '0.95rem', fontWeight: 700 }}>{feat.title}</h4>
                      <p style={{ margin: 0, fontSize: '0.8rem', color: 'var(--text-muted)', lineHeight: 1.4 }}>
                        {feat.desc}
                      </p>
                    </div>

                    <button
                      onClick={() => handleToggleFeature(feat.key, isEnabled)}
                      style={{
                        width: '48px',
                        height: '26px',
                        borderRadius: '999px',
                        background: isEnabled ? 'var(--primary)' : 'var(--border-color)',
                        border: 'none',
                        cursor: 'pointer',
                        position: 'relative',
                        transition: 'all 0.25s',
                        flexShrink: 0,
                      }}
                    >
                      <span
                        style={{
                          position: 'absolute',
                          top: '3px',
                          left: isEnabled ? '25px' : '3px',
                          width: '20px',
                          height: '20px',
                          borderRadius: '50%',
                          background: 'white',
                          transition: 'all 0.25s',
                          boxShadow: '0 2px 4px rgba(0,0,0,0.2)',
                        }}
                      />
                    </button>
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      )}

      {/* ========================================================================= */}
      {/* TAB 2: STUDIO CONTENT GENERATOR (ANY TOPIC & LESSON)                      */}
      {/* ========================================================================= */}
      {activeTab === 'studio' && (
        <div style={{ display: 'grid', gridTemplateColumns: 'minmax(350px, 440px) 1fr', gap: '28px', alignItems: 'flex-start' }}>
          {/* Left Form: Configuration */}
          <div
            style={{
              background: 'var(--bg-card)',
              borderRadius: '24px',
              padding: '28px',
              border: '1px solid var(--border-color)',
              boxShadow: 'var(--shadow-sm)',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '10px', marginBottom: '18px' }}>
              <Sparkles size={22} color="var(--primary)" />
              <h3 style={{ fontSize: '1.15rem', fontWeight: 800, margin: 0 }}>Soạn Bài Từ Học Liệu Hệ Thống</h3>
            </div>

            <form onSubmit={handleGenerateDraft} style={{ display: 'flex', flexDirection: 'column', gap: '18px' }}>
              {/* 1. Chọn Chủ đề */}
              <div>
                <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                  1. Chọn Chủ đề học tập <span style={{ color: 'var(--danger)' }}>*</span>
                </label>
                <select
                  value={studioTopicId}
                  onChange={handleStudioTopicChange}
                  required
                  style={{
                    width: '100%',
                    padding: '10px 14px',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    background: 'var(--bg-main)',
                    fontSize: '0.875rem',
                    fontWeight: 600,
                  }}
                >
                  <option value="">-- Chọn bất kỳ chủ đề nào hệ thống có --</option>
                  {systemTopics.map((t) => (
                    <option key={t.id} value={t.id}>
                      {t.order ? `#${t.order} ` : ''}{t.title} {t.titleVi ? `(${t.titleVi})` : ''} • Level {t.cefrLevel || 'A1'}
                    </option>
                  ))}
                </select>
              </div>

              {/* 2. Chọn Bài học tham chiếu (nếu có) */}
              <div>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '6px' }}>
                  <label style={{ fontSize: '0.825rem', fontWeight: 700 }}>
                    2. Bài học nguồn tham chiếu (Tùy chọn)
                  </label>
                  {studioSourceLessonId && (
                    <button
                      type="button"
                      onClick={() => setStudioSourceLessonId('')}
                      style={{ background: 'none', border: 'none', color: 'var(--primary)', fontSize: '0.75rem', fontWeight: 600, cursor: 'pointer' }}
                    >
                      Bỏ chọn bài học
                    </button>
                  )}
                </div>
                <select
                  value={studioSourceLessonId}
                  onChange={(e) => setStudioSourceLessonId(e.target.value)}
                  disabled={!studioTopicId}
                  style={{
                    width: '100%',
                    padding: '10px 14px',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    background: studioTopicId ? 'var(--bg-main)' : 'var(--bg-subtle)',
                    fontSize: '0.85rem',
                    fontWeight: 500,
                  }}
                >
                  <option value="">
                    {!studioTopicId
                      ? '-- Vui lòng chọn chủ đề trước --'
                      : studioTopicLessons.length > 0
                      ? '-- Chọn bài học có sẵn làm tài liệu nguồn (hoặc để trống để tạo bài mới) --'
                      : '-- Chủ đề này chưa có bài học nào, AI sẽ tạo mới từ đầu --'}
                  </option>
                  {studioTopicLessons.map((l) => (
                    <option key={l.id} value={l.id}>
                      Bài {l.order || '•'}: {l.title} {l.status === 'published' ? '✓ (Đã công bố)' : '(Bản nháp)'}
                    </option>
                  ))}
                </select>

                {/* Display source lesson snippet if chosen */}
                {selectedStudioLesson && (
                  <div
                    style={{
                      marginTop: '8px',
                      padding: '10px 12px',
                      background: 'rgba(79, 70, 229, 0.05)',
                      border: '1px solid rgba(79, 70, 229, 0.15)',
                      borderRadius: '10px',
                      fontSize: '0.8rem',
                      color: 'var(--text-muted)',
                    }}
                  >
                    <div style={{ fontWeight: 700, color: 'var(--primary)', marginBottom: '4px' }}>
                      Nội dung bài học nguồn sẽ được AI dùng làm ngữ cảnh:
                    </div>
                    <div style={{ maxHeight: '60px', overflowY: 'auto', fontStyle: 'italic', lineHeight: 1.4 }}>
                      "{selectedStudioLesson.transcriptEn || selectedStudioLesson.transcript || selectedStudioLesson.instructions || 'Chưa có transcript văn bản'}"
                    </div>
                  </div>
                )}
              </div>

              {/* 3. Loại bài tập */}
              <div>
                <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                  3. Phương pháp & Loại bài tập cần tạo <span style={{ color: 'var(--danger)' }}>*</span>
                </label>
                <select
                  value={studioType}
                  onChange={(e) => setStudioType(e.target.value)}
                  style={{
                    width: '100%',
                    padding: '10px 14px',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    background: 'var(--bg-main)',
                    fontSize: '0.875rem',
                    fontWeight: 600,
                  }}
                >
                  <optgroup label="Nhóm Luyện Nghe">
                    <option value="listening_mcq">Nghe trắc nghiệm (Multiple Choice)</option>
                    <option value="listening_fill_blank">Nghe điền từ (Fill in the Blanks)</option>
                    <option value="listening_word_order">Nghe sắp xếp thứ tự từ (Word Order)</option>
                    <option value="listening_image_choice">Nghe chọn hình đúng (Image Choice)</option>
                  </optgroup>
                  <optgroup label="Nhóm Luyện Nói">
                    <option value="speaking_shadowing">Luyện nhắc lại (Shadowing)</option>
                    <option value="speaking_guided">Nói theo câu mẫu (Guided Speaking)</option>
                    <option value="speaking_roleplay">Hội thoại nhập vai (Role-play)</option>
                    <option value="speaking_situational">Nói theo tình huống thực tế (Situational)</option>
                  </optgroup>
                </select>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
                <div>
                  <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                    Trình độ CEFR
                  </label>
                  <select
                    value={studioLevel}
                    onChange={(e) => setStudioLevel(e.target.value)}
                    style={{
                      width: '100%',
                      padding: '10px 14px',
                      borderRadius: '12px',
                      border: '1px solid var(--border-color)',
                      background: 'var(--bg-main)',
                      fontSize: '0.875rem',
                      fontWeight: 600,
                    }}
                  >
                    <option value="A1">A1 (Cơ bản nhập môn)</option>
                    <option value="A1-A2">A1–A2 (Tiền trung cấp)</option>
                    <option value="A2">A2 (Trung cấp giao tiếp)</option>
                    <option value="B1">B1 (Nâng cao)</option>
                  </select>
                </div>

                <div>
                  <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                    Số lượng câu
                  </label>
                  <input
                    type="number"
                    min="1"
                    max="5"
                    value={studioCount}
                    onChange={(e) => setStudioCount(parseInt(e.target.value, 10) || 3)}
                    style={{
                      width: '100%',
                      padding: '10px 14px',
                      borderRadius: '12px',
                      border: '1px solid var(--border-color)',
                      background: 'var(--bg-main)',
                      fontSize: '0.875rem',
                      fontWeight: 600,
                    }}
                  />
                </div>
              </div>

              <div>
                <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                  Yêu cầu hoặc Lưu ý sư phạm (Tùy chọn)
                </label>
                <textarea
                  rows="2"
                  value={studioNote}
                  onChange={(e) => setStudioNote(e.target.value)}
                  placeholder="Ví dụ: Tập trung vào từ vựng giao tiếp thực tế, mẫu câu hỏi mở và giải thích ngắn gọn bằng tiếng Việt..."
                  style={{
                    width: '100%',
                    padding: '10px 14px',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    background: 'var(--bg-main)',
                    fontSize: '0.85rem',
                    fontFamily: 'inherit',
                  }}
                />
              </div>

              <button
                type="submit"
                disabled={studioGenerating || !studioTopicId}
                className="btn btn-primary"
                style={{
                  padding: '14px',
                  borderRadius: '14px',
                  fontWeight: 700,
                  fontSize: '0.95rem',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  gap: '10px',
                  marginTop: '8px',
                }}
              >
                {studioGenerating ? (
                  <>
                    <RefreshCw size={18} className="spin" />
                    <span>AI đang phân tích học liệu & tạo bài...</span>
                  </>
                ) : (
                  <>
                    <Sparkles size={18} />
                    <span>✨ AI Sinh Bài Học Bản Nháp</span>
                  </>
                )}
              </button>
            </form>
          </div>

          {/* Right Preview Panel */}
          <div
            style={{
              background: 'var(--bg-card)',
              borderRadius: '24px',
              padding: '28px',
              border: '1px solid var(--border-color)',
              minHeight: '480px',
              display: 'flex',
              flexDirection: 'column',
            }}
          >
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '20px', flexWrap: 'wrap', gap: '10px' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
                <FileCheck2 size={22} color="var(--success)" />
                <h3 style={{ fontSize: '1.15rem', fontWeight: 800, margin: 0 }}>Bản Xem Trước Bài Học (AI Preview)</h3>
              </div>

              {studioDraft && (
                <button
                  onClick={handleSaveDraftToExercises}
                  disabled={savingDraft}
                  className="btn"
                  style={{
                    background: 'var(--success)',
                    color: 'white',
                    fontWeight: 700,
                    padding: '10px 18px',
                    borderRadius: '12px',
                    display: 'flex',
                    alignItems: 'center',
                    gap: '8px',
                    boxShadow: '0 4px 12px rgba(16, 185, 129, 0.3)',
                  }}
                >
                  {savingDraft ? <RefreshCw size={16} className="spin" /> : <CheckCircle2 size={16} />}
                  <span>Lưu vào Kho Bài Tập (Bản nháp)</span>
                </button>
              )}
            </div>

            {studioGenerating ? (
              <div
                style={{
                  flex: 1,
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  justifyContent: 'center',
                  gap: '16px',
                  color: 'var(--text-muted)',
                }}
              >
                <div
                  style={{
                    width: '64px',
                    height: '64px',
                    borderRadius: '50%',
                    background: 'rgba(79, 70, 229, 0.1)',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    color: 'var(--primary)',
                  }}
                >
                  <Sparkles size={32} className="spin" />
                </div>
                <div style={{ textAlign: 'center' }}>
                  <h4 style={{ margin: '0 0 6px', fontWeight: 800, color: 'var(--text-main)' }}>
                    Gemini đang nghiên cứu chủ đề & học liệu...
                  </h4>
                  <p style={{ margin: 0, fontSize: '0.85rem' }}>
                    Áp dụng tiêu chuẩn sư phạm, tạo câu hỏi có đáp án đúng và lời giải thích tiếng Việt.
                  </p>
                </div>
              </div>
            ) : studioDraft ? (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '18px' }}>
                {/* Title & Metadata */}
                <div
                  style={{
                    background: 'var(--bg-subtle)',
                    padding: '18px 20px',
                    borderRadius: '16px',
                    border: '1px solid var(--border-color)',
                  }}
                >
                  <div style={{ display: 'flex', gap: '8px', marginBottom: '8px' }}>
                    <span className="badge badge-primary">{studioDraft.type}</span>
                    <span className="badge badge-neutral">{studioDraft.cefrLevel}</span>
                    <span className="badge" style={{ background: '#fef3c7', color: '#92400e' }}>
                      Bản nháp (Draft)
                    </span>
                  </div>
                  <h2 style={{ fontSize: '1.25rem', fontWeight: 800, margin: '0 0 4px', color: 'var(--text-main)' }}>
                    {studioDraft.title}
                  </h2>
                  <div style={{ fontSize: '0.9rem', color: 'var(--text-muted)', fontWeight: 600 }}>
                    {studioDraft.titleVi}
                  </div>
                  {studioDraft.instructions && (
                    <div style={{ marginTop: '10px', fontSize: '0.85rem', color: 'var(--text-muted)', fontStyle: 'italic' }}>
                      👉 {studioDraft.instructions}
                    </div>
                  )}
                </div>

                {/* Transcripts */}
                {(studioDraft.transcriptEn || studioDraft.transcriptVi) && (
                  <div
                    style={{
                      background: 'rgba(248, 250, 252, 0.8)',
                      borderRadius: '16px',
                      padding: '16px 20px',
                      border: '1px solid var(--border-color)',
                    }}
                  >
                    <h4 style={{ margin: '0 0 8px', fontSize: '0.85rem', fontWeight: 800, color: 'var(--primary)' }}>
                      Transcript Mẫu Phục Vụ Bài Tập:
                    </h4>
                    <p style={{ margin: '0 0 8px', fontSize: '0.9rem', fontWeight: 600, color: 'var(--text-main)' }}>
                      "{studioDraft.transcriptEn}"
                    </p>
                    <p style={{ margin: 0, fontSize: '0.85rem', color: 'var(--text-muted)' }}>
                      Dịch nghĩa: {studioDraft.transcriptVi}
                    </p>
                  </div>
                )}

                {/* Questions */}
                {studioDraft.questions && studioDraft.questions.length > 0 && (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
                    <h4 style={{ margin: 0, fontSize: '0.95rem', fontWeight: 800 }}>
                      Danh Sách Câu Hỏi ({studioDraft.questions.length}):
                    </h4>
                    {studioDraft.questions.map((q, idx) => (
                      <div
                        key={idx}
                        style={{
                          background: 'white',
                          borderRadius: '14px',
                          padding: '16px',
                          border: '1px solid var(--border-color)',
                          boxShadow: 'var(--shadow-sm)',
                        }}
                      >
                        <div style={{ fontWeight: 700, marginBottom: '8px', fontSize: '0.9rem' }}>
                          Câu {idx + 1}: {q.prompt}
                        </div>
                        {q.options && q.options.length > 0 && (
                          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '8px', marginBottom: '10px' }}>
                            {q.options.map((opt, optIdx) => {
                              const isCorrect = q.correctAnswers?.includes(opt);
                              return (
                                <div
                                  key={optIdx}
                                  style={{
                                    padding: '8px 12px',
                                    borderRadius: '8px',
                                    fontSize: '0.825rem',
                                    background: isCorrect ? 'var(--success-light)' : 'var(--bg-subtle)',
                                    color: isCorrect ? 'var(--success)' : 'var(--text-main)',
                                    fontWeight: isCorrect ? 700 : 500,
                                    border: isCorrect ? '1px solid var(--success-border)' : '1px solid transparent',
                                  }}
                                >
                                  {opt} {isCorrect && '✓'}
                                </div>
                              );
                            })}
                          </div>
                        )}
                        <div
                          style={{
                            fontSize: '0.825rem',
                            color: 'var(--text-muted)',
                            background: 'var(--bg-subtle)',
                            padding: '8px 12px',
                            borderRadius: '8px',
                          }}
                        >
                          <strong>Giải thích:</strong> {q.explanation}
                        </div>
                      </div>
                    ))}
                  </div>
                )}

                {/* Speaking details preview */}
                {studioDraft.speakingDetails && (
                  <div
                    style={{
                      background: 'white',
                      borderRadius: '14px',
                      padding: '16px',
                      border: '1px solid var(--border-color)',
                    }}
                  >
                    <h4 style={{ margin: '0 0 10px', fontSize: '0.95rem', fontWeight: 800, color: 'var(--primary)' }}>
                      Chi Tiết Luyện Nói:
                    </h4>
                    {studioDraft.speakingDetails.scenario && (
                      <p style={{ margin: '0 0 8px', fontSize: '0.85rem' }}>
                        <strong>Bối cảnh:</strong> {studioDraft.speakingDetails.scenario}
                      </p>
                    )}
                    {studioDraft.speakingDetails.referenceText && (
                      <p style={{ margin: '0 0 8px', fontSize: '0.85rem' }}>
                        <strong>Câu mẫu chuẩn:</strong> {studioDraft.speakingDetails.referenceText}
                      </p>
                    )}
                    {studioDraft.speakingDetails.suggestedAnswer && (
                      <p style={{ margin: '0 0 8px', fontSize: '0.85rem' }}>
                        <strong>Câu trả lời gợi ý:</strong> {studioDraft.speakingDetails.suggestedAnswer}
                      </p>
                    )}
                  </div>
                )}
              </div>
            ) : (
              <div
                style={{
                  flex: 1,
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  justifyContent: 'center',
                  gap: '12px',
                  color: 'var(--text-dim)',
                }}
              >
                <Layers size={48} strokeWidth={1.5} />
                <p style={{ margin: 0, fontSize: '0.9rem', fontWeight: 600 }}>
                  Chọn một chủ đề trong hệ thống và bấm "AI Sinh Bài Học Bản Nháp"
                </p>
              </div>
            )}
          </div>
        </div>
      )}

      {/* ========================================================================= */}
      {/* TAB 3: SPEAKING EVALUATION SANDBOX (FROM SYSTEM LESSONS)                  */}
      {/* ========================================================================= */}
      {activeTab === 'sandbox' && (
        <div style={{ display: 'grid', gridTemplateColumns: 'minmax(350px, 460px) 1fr', gap: '28px', alignItems: 'flex-start' }}>
          {/* Input Sandbox */}
          <div
            style={{
              background: 'var(--bg-card)',
              borderRadius: '24px',
              padding: '28px',
              border: '1px solid var(--border-color)',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '10px', marginBottom: '18px' }}>
              <Mic size={22} color="var(--primary)" />
              <h3 style={{ fontSize: '1.15rem', fontWeight: 800, margin: 0 }}>Thử Nghiệm Đánh Giá Theo Bài Học</h3>
            </div>

            <form onSubmit={handleTestSpeaking} style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
              {/* Dropdown nạp bài học thực tế từ hệ thống */}
              <div
                style={{
                  background: 'rgba(79, 70, 229, 0.05)',
                  padding: '12px 14px',
                  borderRadius: '14px',
                  border: '1px solid rgba(79, 70, 229, 0.15)',
                }}
              >
                <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: 'var(--primary)', marginBottom: '6px' }}>
                  🎯 Chọn bài học trong hệ thống để tự động nạp câu mẫu:
                </label>
                <select
                  value={sandboxSelectedLessonId}
                  onChange={handleSandboxLessonPick}
                  style={{
                    width: '100%',
                    padding: '8px 12px',
                    borderRadius: '10px',
                    border: '1px solid var(--border-color)',
                    background: 'white',
                    fontSize: '0.825rem',
                    fontWeight: 600,
                  }}
                >
                  <option value="">-- Hoặc tự nhập câu mẫu thủ công --</option>
                  {systemExercises.map((l) => {
                    const topObj = systemTopics.find((t) => t.id === (l.topicId?.id || l.topicId));
                    return (
                      <option key={l.id} value={l.id}>
                        {topObj ? `[${topObj.title}] ` : ''}{l.title} ({l.type})
                      </option>
                    );
                  })}
                </select>
              </div>

              <div>
                <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                  Câu mẫu / Đáp án chuẩn của bài học (Reference Text)
                </label>
                <textarea
                  rows="2"
                  value={sandboxRefText}
                  onChange={(e) => setSandboxRefText(e.target.value)}
                  required
                  placeholder="Câu mẫu tiếng Anh chuẩn mà người học cần nói..."
                  style={{
                    width: '100%',
                    padding: '10px 14px',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    background: 'var(--bg-main)',
                    fontSize: '0.875rem',
                    fontFamily: 'inherit',
                  }}
                />
              </div>

              <div>
                <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                  Transcript câu người học nói thử (Student Transcript)
                </label>
                <textarea
                  rows="2"
                  value={sandboxStudentText}
                  onChange={(e) => setSandboxStudentText(e.target.value)}
                  required
                  placeholder="Nhập câu người học nói (hoặc câu có lỗi để test khả năng bắt lỗi của AI)..."
                  style={{
                    width: '100%',
                    padding: '10px 14px',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    background: 'var(--bg-main)',
                    fontSize: '0.875rem',
                    fontFamily: 'inherit',
                  }}
                />
              </div>

              <div>
                <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                  Bối cảnh bài học (Context)
                </label>
                <input
                  type="text"
                  value={sandboxContext}
                  onChange={(e) => setSandboxContext(e.target.value)}
                  style={{
                    width: '100%',
                    padding: '10px 14px',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    background: 'var(--bg-main)',
                    fontSize: '0.875rem',
                  }}
                />
              </div>

              <button
                type="submit"
                disabled={sandboxTesting}
                className="btn btn-primary"
                style={{
                  padding: '14px',
                  borderRadius: '14px',
                  fontWeight: 700,
                  fontSize: '0.95rem',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  gap: '10px',
                  marginTop: '6px',
                }}
              >
                {sandboxTesting ? (
                  <>
                    <RefreshCw size={18} className="spin" />
                    <span>Gemini đang thẩm định câu nói theo bài học...</span>
                  </>
                ) : (
                  <>
                    <Zap size={18} />
                    <span>Chạy Thử Nghiệm AI Đánh Giá</span>
                  </>
                )}
              </button>
            </form>
          </div>

          {/* Result Sandbox */}
          <div
            style={{
              background: 'var(--bg-card)',
              borderRadius: '24px',
              padding: '28px',
              border: '1px solid var(--border-color)',
              minHeight: '440px',
            }}
          >
            <h3 style={{ fontSize: '1.15rem', fontWeight: 800, margin: '0 0 20px', display: 'flex', alignItems: 'center', gap: '10px' }}>
              <CheckCircle2 size={22} color="var(--primary)" />
              <span>Kết Quả Đánh Giá Sư Phạm (JSON Schema Verified)</span>
            </h3>

            {sandboxTesting ? (
              <div
                style={{
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  justifyContent: 'center',
                  padding: '60px 0',
                  gap: '12px',
                  color: 'var(--text-muted)',
                }}
              >
                <RefreshCw size={36} className="spin" color="var(--primary)" />
                <p style={{ margin: 0, fontWeight: 600 }}>Đang phân tích ngữ pháp & từ vựng theo bối cảnh bài học...</p>
              </div>
            ) : sandboxResult ? (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
                {/* Score & Acceptance Banner */}
                <div
                  style={{
                    background: sandboxResult.isAcceptable ? 'var(--success-light)' : 'var(--danger-light)',
                    border: `1px solid ${sandboxResult.isAcceptable ? 'var(--success-border)' : 'var(--danger-border)'}`,
                    borderRadius: '16px',
                    padding: '20px',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
                    <div
                      style={{
                        width: '42px',
                        height: '42px',
                        borderRadius: '50%',
                        background: sandboxResult.isAcceptable ? 'var(--success)' : 'var(--danger)',
                        color: 'white',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        fontWeight: 800,
                      }}
                    >
                      {sandboxResult.similarityScore || 0}%
                    </div>
                    <div>
                      <h4 style={{ margin: 0, fontWeight: 800, fontSize: '1rem', color: sandboxResult.isAcceptable ? 'var(--success)' : 'var(--danger)' }}>
                        {sandboxResult.isAcceptable ? 'Nội dung đạt yêu cầu bài học' : 'Cần cải thiện thêm'}
                      </h4>
                      <p style={{ margin: 0, fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                        {sandboxResult.similarityScore >= 80 ? 'Diễn đạt tự nhiên, chuẩn ý bài học' : 'Có một số lỗi ngữ pháp hoặc dùng từ chưa phù hợp'}
                      </p>
                    </div>
                  </div>

                  <span className={`badge ${sandboxResult.isAcceptable ? 'badge-success' : 'badge-danger'}`}>
                    {sandboxResult.status || 'success'}
                  </span>
                </div>

                {/* Content Feedback */}
                <div style={{ background: 'var(--bg-subtle)', borderRadius: '16px', padding: '16px', border: '1px solid var(--border-color)' }}>
                  <h4 style={{ margin: '0 0 6px', fontSize: '0.85rem', fontWeight: 800, color: 'var(--primary)' }}>
                    Nhận xét nội dung (Tiếng Việt):
                  </h4>
                  <p style={{ margin: 0, fontSize: '0.9rem', color: 'var(--text-main)', lineHeight: 1.5 }}>
                    {sandboxResult.contentFeedback}
                  </p>
                </div>

                {/* Vocabulary & Grammar Issues */}
                {sandboxResult.vocabularyGrammarIssues && sandboxResult.vocabularyGrammarIssues.length > 0 && (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
                    <h4 style={{ margin: 0, fontSize: '0.85rem', fontWeight: 800, color: 'var(--accent-orange)' }}>
                      Chi Tiết Lỗi Cần Sửa:
                    </h4>
                    {sandboxResult.vocabularyGrammarIssues.map((issue, idx) => (
                      <div
                        key={idx}
                        style={{
                          background: 'white',
                          borderRadius: '12px',
                          padding: '12px 16px',
                          border: '1px solid var(--border-color)',
                          fontSize: '0.85rem',
                        }}
                      >
                        <div style={{ display: 'flex', gap: '10px', alignItems: 'center', marginBottom: '4px' }}>
                          <span style={{ textDecoration: 'line-through', color: 'var(--danger)', fontWeight: 600 }}>
                            {issue.original}
                          </span>
                          <ArrowRight size={14} color="var(--text-muted)" />
                          <span style={{ color: 'var(--success)', fontWeight: 700 }}>{issue.correction}</span>
                        </div>
                        <div style={{ color: 'var(--text-muted)', fontSize: '0.8rem' }}>{issue.reason}</div>
                      </div>
                    ))}
                  </div>
                )}

                {/* Suggested Correction */}
                {sandboxResult.suggestedCorrection && (
                  <div
                    style={{
                      background: 'rgba(238, 242, 255, 0.7)',
                      borderRadius: '16px',
                      padding: '16px',
                      border: '1px solid var(--border-color)',
                    }}
                  >
                    <h4 style={{ margin: '0 0 6px', fontSize: '0.85rem', fontWeight: 800, color: 'var(--primary)' }}>
                      Câu Gợi Ý Sửa Hoàn Chỉnh:
                    </h4>
                    <p style={{ margin: 0, fontSize: '0.925rem', fontWeight: 700, color: 'var(--primary-dark)' }}>
                      "{sandboxResult.suggestedCorrection}"
                    </p>
                  </div>
                )}

                {/* Encouragement */}
                {sandboxResult.encouragement && (
                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px', fontSize: '0.85rem', color: 'var(--text-muted)' }}>
                    <Lightbulb size={16} color="var(--accent-amber)" />
                    <span>{sandboxResult.encouragement}</span>
                  </div>
                )}
              </div>
            ) : (
              <div
                style={{
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  justifyContent: 'center',
                  padding: '80px 0',
                  gap: '12px',
                  color: 'var(--text-dim)',
                }}
              >
                <Bot size={44} strokeWidth={1.5} />
                <p style={{ margin: 0, fontSize: '0.9rem', fontWeight: 600 }}>
                  Chọn một bài học trong hệ thống để tự động nạp câu mẫu và bắt đầu kiểm thử
                </p>
              </div>
            )}
          </div>
        </div>
      )}

      {/* ========================================================================= */}
      {/* TAB 4: LESSON VOCABULARY & CONTEXTUAL LEXICON                            */}
      {/* ========================================================================= */}
      {activeTab === 'dictionary' && (
        <div style={{ display: 'grid', gridTemplateColumns: 'minmax(350px, 440px) 1fr', gap: '28px', alignItems: 'flex-start' }}>
          {/* Controls: Pick Lesson & Term */}
          <div
            style={{
              background: 'var(--bg-card)',
              borderRadius: '24px',
              padding: '28px',
              border: '1px solid var(--border-color)',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '10px', marginBottom: '18px' }}>
              <BookText size={22} color="var(--primary)" />
              <h3 style={{ fontSize: '1.15rem', fontWeight: 800, margin: 0 }}>Từ Vựng Theo Bài Học & Chủ Đề</h3>
            </div>

            <div style={{ display: 'flex', flexDirection: 'column', gap: '16px' }}>
              {/* Select Topic */}
              <div>
                <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                  1. Chọn Chủ đề học tập
                </label>
                <select
                  value={dictTopicId}
                  onChange={(e) => {
                    setDictTopicId(e.target.value);
                    setDictLessonId('');
                    setDictContext('');
                    setExtractedVocabList(null);
                    setDictResult(null);
                  }}
                  style={{
                    width: '100%',
                    padding: '10px 14px',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    background: 'var(--bg-main)',
                    fontSize: '0.875rem',
                    fontWeight: 600,
                  }}
                >
                  <option value="">-- Tất cả chủ đề trong hệ thống --</option>
                  {systemTopics.map((t) => (
                    <option key={t.id} value={t.id}>
                      {t.title} {t.titleVi ? `(${t.titleVi})` : ''}
                    </option>
                  ))}
                </select>
              </div>

              {/* Select Lesson */}
              <div>
                <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                  2. Chọn Bài học cụ thể trong hệ thống
                </label>
                <select
                  value={dictLessonId}
                  onChange={handleDictLessonChange}
                  disabled={!dictTopicId}
                  style={{
                    width: '100%',
                    padding: '10px 14px',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    background: dictTopicId ? 'var(--bg-main)' : 'var(--bg-subtle)',
                    fontSize: '0.85rem',
                    fontWeight: 600,
                  }}
                >
                  <option value="">
                    {!dictTopicId ? '-- Vui lòng chọn chủ đề trước --' : '-- Chọn bài học để xem transcript & từ vựng --'}
                  </option>
                  {dictTopicLessons.map((l) => (
                    <option key={l.id} value={l.id}>
                      Bài {l.order || '•'}: {l.title}
                    </option>
                  ))}
                </select>
              </div>

              {/* Action: Auto-extract Core Vocabulary */}
              {selectedDictLesson && (
                <div
                  style={{
                    background: 'rgba(79, 70, 229, 0.06)',
                    border: '1px solid rgba(79, 70, 229, 0.18)',
                    borderRadius: '14px',
                    padding: '14px',
                  }}
                >
                  <div style={{ fontSize: '0.825rem', fontWeight: 700, color: 'var(--primary)', marginBottom: '8px' }}>
                    ✨ Tính năng tự động quét từ vựng bài học:
                  </div>
                  <button
                    type="button"
                    onClick={handleExtractLessonVocab}
                    disabled={extractingVocab}
                    className="btn"
                    style={{
                      width: '100%',
                      background: 'var(--primary)',
                      color: 'white',
                      fontWeight: 700,
                      padding: '10px',
                      borderRadius: '10px',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: '8px',
                      boxShadow: '0 4px 10px rgba(79, 70, 229, 0.25)',
                    }}
                  >
                    {extractingVocab ? (
                      <>
                        <RefreshCw size={16} className="spin" />
                        <span>AI đang đọc transcript và trích xuất từ vựng...</span>
                      </>
                    ) : (
                      <>
                        <Sparkles size={16} color="#fef08a" />
                        <span>Trích Xuất Từ Vựng Cốt Lõi Từ Bài Này</span>
                      </>
                    )}
                  </button>
                </div>
              )}

              {/* Form: Lookup Specific Term */}
              <form onSubmit={handleLookupTerm} style={{ display: 'flex', flexDirection: 'column', gap: '14px', marginTop: '4px' }}>
                <div style={{ borderTop: '1px dashed var(--border-color)', paddingTop: '14px' }}>
                  <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                    Hoặc tra cứu từ / cụm từ bất kỳ: <span style={{ color: 'var(--danger)' }}>*</span>
                  </label>
                  <input
                    type="text"
                    value={dictTerm}
                    onChange={(e) => setDictTerm(e.target.value)}
                    placeholder="Ví dụ: orientation, floor plan, scale, dimension..."
                    required
                    style={{
                      width: '100%',
                      padding: '10px 14px',
                      borderRadius: '12px',
                      border: '1px solid var(--border-color)',
                      background: 'var(--bg-main)',
                      fontSize: '0.9rem',
                      fontWeight: 700,
                    }}
                  />
                </div>

                <div>
                  <label style={{ display: 'block', fontSize: '0.825rem', fontWeight: 700, marginBottom: '6px' }}>
                    Câu ngữ cảnh (Context)
                  </label>
                  <textarea
                    rows="3"
                    value={dictContext}
                    onChange={(e) => setDictContext(e.target.value)}
                    placeholder="Câu trong bài học chứa từ này để AI giải nghĩa chuẩn xác nhất..."
                    style={{
                      width: '100%',
                      padding: '10px 14px',
                      borderRadius: '12px',
                      border: '1px solid var(--border-color)',
                      background: 'var(--bg-main)',
                      fontSize: '0.85rem',
                      fontFamily: 'inherit',
                    }}
                  />
                </div>

                <button
                  type="submit"
                  disabled={dictLoading || !dictTerm.trim()}
                  className="btn btn-primary"
                  style={{
                    padding: '12px',
                    borderRadius: '12px',
                    fontWeight: 700,
                    fontSize: '0.9rem',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    gap: '8px',
                  }}
                >
                  {dictLoading ? (
                    <>
                      <RefreshCw size={16} className="spin" />
                      <span>Đang tra cứu từ điển...</span>
                    </>
                  ) : (
                    <>
                      <Search size={16} />
                      <span>Tra Cứu Nghĩa Theo Ngữ Cảnh</span>
                    </>
                  )}
                </button>
              </form>
            </div>
          </div>

          {/* Right Panel: Extracted Vocabulary or Single Term Result */}
          <div
            style={{
              background: 'var(--bg-card)',
              borderRadius: '24px',
              padding: '28px',
              border: '1px solid var(--border-color)',
              minHeight: '440px',
            }}
          >
            <h3 style={{ fontSize: '1.15rem', fontWeight: 800, margin: '0 0 20px', display: 'flex', alignItems: 'center', gap: '10px' }}>
              <BookOpen size={22} color="var(--primary)" />
              <span>
                {extractedVocabList
                  ? `Từ Vựng Cốt Lõi Trích Xuất: ${selectedDictLesson?.title || 'Bài học'}`
                  : 'Định Nghĩa & Ngữ Cảnh Từ Vựng'}
              </span>
            </h3>

            {/* View A: Extracted Vocabulary List from Lesson */}
            {extractedVocabList && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
                <div
                  style={{
                    background: 'var(--bg-subtle)',
                    padding: '12px 16px',
                    borderRadius: '12px',
                    fontSize: '0.85rem',
                    color: 'var(--text-muted)',
                  }}
                >
                  AI đã phân tích transcript bài học và tự động chọn lọc <strong>{extractedVocabList.length} từ vựng</strong> trọng tâm:
                </div>

                <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))', gap: '12px' }}>
                  {extractedVocabList.map((item, idx) => (
                    <div
                      key={idx}
                      style={{
                        background: 'white',
                        borderRadius: '14px',
                        padding: '16px',
                        border: '1px solid var(--border-color)',
                        boxShadow: 'var(--shadow-sm)',
                        display: 'flex',
                        flexDirection: 'column',
                        gap: '6px',
                      }}
                    >
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline' }}>
                        <span style={{ fontSize: '1.05rem', fontWeight: 800, color: 'var(--primary-dark)' }}>
                          {item.term}
                        </span>
                        <span style={{ fontSize: '0.75rem', color: 'var(--text-dim)', fontFamily: 'monospace' }}>
                          {item.ipa}
                        </span>
                      </div>
                      <div style={{ display: 'flex', gap: '6px', alignItems: 'center' }}>
                        <span className="badge badge-primary" style={{ fontSize: '0.7rem' }}>
                          {item.partOfSpeech}
                        </span>
                        <span style={{ fontSize: '0.875rem', fontWeight: 700, color: 'var(--text-main)' }}>
                          {item.meaningVi}
                        </span>
                      </div>
                      {item.example && (
                        <div
                          style={{
                            fontSize: '0.8rem',
                            color: 'var(--text-muted)',
                            background: 'var(--bg-subtle)',
                            padding: '6px 10px',
                            borderRadius: '8px',
                            marginTop: '4px',
                            fontStyle: 'italic',
                          }}
                        >
                          "{item.example}"
                        </div>
                      )}
                    </div>
                  ))}
                </div>
              </div>
            )}

            {/* View B: Single Term Result */}
            {dictResult && !extractedVocabList && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: '18px' }}>
                <div
                  style={{
                    background: 'linear-gradient(135deg, rgba(79, 70, 229, 0.08) 0%, rgba(99, 102, 241, 0.04) 100%)',
                    borderRadius: '18px',
                    padding: '20px 24px',
                    border: '1px solid var(--border-color)',
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'baseline', gap: '14px', flexWrap: 'wrap', marginBottom: '8px' }}>
                    <h2 style={{ fontSize: '1.6rem', fontWeight: 800, margin: 0, color: 'var(--primary-dark)' }}>
                      {dictResult.term}
                    </h2>
                    <span style={{ fontSize: '1.05rem', color: 'var(--text-muted)', fontFamily: 'monospace' }}>
                      {dictResult.ipa}
                    </span>
                    <span className="badge badge-primary">{dictResult.partOfSpeech}</span>
                    {dictResult.topicDomain && (
                      <span className="badge badge-neutral">{dictResult.topicDomain}</span>
                    )}
                  </div>

                  <div style={{ fontSize: '1.15rem', fontWeight: 700, color: 'var(--text-main)', marginTop: '8px' }}>
                    🇻🇳 {dictResult.contextMeaningVi}
                  </div>
                </div>

                {dictResult.explanation && (
                  <div style={{ background: 'var(--bg-subtle)', borderRadius: '16px', padding: '16px', border: '1px solid var(--border-color)' }}>
                    <h4 style={{ margin: '0 0 6px', fontSize: '0.85rem', fontWeight: 800, color: 'var(--primary)' }}>
                      Giải thích theo ngữ cảnh bài học:
                    </h4>
                    <p style={{ margin: 0, fontSize: '0.9rem', color: 'var(--text-muted)', lineHeight: 1.5 }}>
                      {dictResult.explanation}
                    </p>
                  </div>
                )}

                {dictResult.examples && dictResult.examples.length > 0 && (
                  <div>
                    <h4 style={{ margin: '0 0 10px', fontSize: '0.9rem', fontWeight: 800 }}>Ví Dụ Bài Học:</h4>
                    <div style={{ display: 'flex', flexDirection: 'column', gap: '8px' }}>
                      {dictResult.examples.map((ex, idx) => (
                        <div
                          key={idx}
                          style={{
                            background: 'white',
                            borderRadius: '12px',
                            padding: '12px 16px',
                            border: '1px solid var(--border-color)',
                            fontSize: '0.875rem',
                          }}
                        >
                          <div style={{ fontWeight: 600, color: 'var(--text-main)', marginBottom: '4px' }}>
                            "{ex.en}"
                          </div>
                          <div style={{ color: 'var(--text-muted)', fontSize: '0.825rem' }}>👉 {ex.vi}</div>
                        </div>
                      ))}
                    </div>
                  </div>
                )}
              </div>
            )}

            {/* Empty State */}
            {!extractedVocabList && !dictResult && (
              <div
                style={{
                  display: 'flex',
                  flexDirection: 'column',
                  alignItems: 'center',
                  justifyContent: 'center',
                  padding: '80px 0',
                  gap: '12px',
                  color: 'var(--text-dim)',
                }}
              >
                <BookOpen size={44} strokeWidth={1.5} />
                <p style={{ margin: 0, fontSize: '0.9rem', fontWeight: 600, textAlign: 'center', maxWidth: '400px' }}>
                  Chọn một bài học trong hệ thống để tự động trích xuất các từ vựng cốt lõi hoặc tra cứu nghĩa theo ngữ cảnh
                </p>
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
