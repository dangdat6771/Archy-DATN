import React, { useEffect, useRef, useState } from 'react';
import {
  Mic,
  RefreshCw,
  CheckCircle2,
  Clock,
  Send,
  AlertCircle,
  Volume2,
  User,
  Sparkles,
} from 'lucide-react';
import { api } from '../core/api/client';

const QUICK_COMMENTS = [
  'Phát âm rõ ràng, vận dụng tốt từ vựng chuyên ngành Kiến trúc.',
  'Ý tưởng trả lời sát tình huống, trình bày mạch lạc và tự tin.',
  'Cần chú ý thêm âm cuối (-s/-ed) và ngữ điệu khi kết thúc câu.',
  'Nên bổ sung thêm từ khóa chuyên ngành đã gợi ý để câu trả lời đầy đủ hơn.',
];

const API_ORIGIN = (import.meta.env.VITE_API_URL || 'http://localhost:4000/api/v1').replace(/\/api\/v1\/?$/, '');

function resolveMediaUrl(raw) {
  if (!raw) return '';
  if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
  return `${API_ORIGIN}${raw.startsWith('/') ? '' : '/'}${raw}`;
}

export default function SpeakingGradingPage() {
  const [items, setItems] = useState([]);
  const [pendingCount, setPendingCount] = useState(0);
  const [statusFilter, setStatusFilter] = useState('pending_grade');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  const [selected, setSelected] = useState(null);
  const [rubric, setRubric] = useState({
    content: 80,
    vocab: 75,
    grammar: 75,
    pronunciation: 80,
  });
  const [feedback, setFeedback] = useState('');
  const [saving, setSaving] = useState(false);
  const [saveSuccess, setSaveSuccess] = useState(null);
  const [playbackRate, setPlaybackRate] = useState(1.0);
  const audioRef = useRef(null);

  async function fetchSubmissions(nextStatus = statusFilter) {
    try {
      setLoading(true);
      setError(null);
      const q = nextStatus ? `?status=${nextStatus}&limit=50` : '?limit=50';
      const res = await api.get(`/admin/situational/submissions${q}`);
      const list = res?.data?.items || [];
      setItems(list);
      setPendingCount(res?.data?.pendingCount || 0);
      if (list.length > 0) {
        const keep = selected ? list.find((i) => i.id === selected.id) : null;
        selectItem(keep || list[0]);
      } else {
        setSelected(null);
      }
    } catch (err) {
      setError(err.message || 'Không thể tải danh sách bài nộp Nói theo tình huống');
    } finally {
      setLoading(false);
    }
  }

  function selectItem(item) {
    setSelected(item);
    setSaveSuccess(null);
    const r = item?.rubric || {};
    setRubric({
      content: r.content ?? 80,
      vocab: r.vocab ?? 75,
      grammar: r.grammar ?? 75,
      pronunciation: r.pronunciation ?? 80,
    });
    setFeedback(item?.lecturerFeedback || '');
    setPlaybackRate(1.0);
  }

  useEffect(() => {
    fetchSubmissions(statusFilter);
  }, [statusFilter]);

  useEffect(() => {
    if (audioRef.current) {
      audioRef.current.playbackRate = playbackRate;
    }
  }, [playbackRate, selected?.id]);

  const computedScore = Math.round(
    rubric.content * 0.3 +
      rubric.vocab * 0.25 +
      rubric.grammar * 0.2 +
      rubric.pronunciation * 0.25
  );
  const isPassed = computedScore >= 60;

  async function handleSaveGrade(e) {
    e.preventDefault();
    if (!selected) return;
    try {
      setSaving(true);
      setError(null);
      await api.post(`/admin/situational/submissions/${selected.id}/grade`, {
        rubric,
        lecturerFeedback: feedback.trim(),
      });
      setSaveSuccess(`Đã lưu điểm (${computedScore}%) và gửi góp ý về ứng dụng sinh viên!`);
      await fetchSubmissions(statusFilter);
    } catch (err) {
      setError(err.message || 'Lỗi khi lưu điểm chấm');
    } finally {
      setSaving(false);
    }
  }

  return (
    <div>
      <div className="page-header">
        <div>
          <h1 className="page-title">
            <Mic size={26} color="#059669" />
            <span>Chấm bài Nói theo tình huống</span>
          </h1>
          <p className="page-subtitle">
            Nghe file ghi âm thật của sinh viên, chấm theo Rubric 4 tiêu chí và gửi góp ý trực tiếp về ứng dụng học tập.
          </p>
        </div>
        <button
          onClick={() => fetchSubmissions(statusFilter)}
          className="btn btn-secondary btn-sm"
          disabled={loading}
        >
          <RefreshCw size={15} className={loading ? 'spin' : ''} />
          <span>Làm mới</span>
        </button>
      </div>

      {error && (
        <div className="alert alert-error" style={{ marginBottom: '16px' }}>
          <AlertCircle size={18} />
          <span>{error}</span>
        </div>
      )}

      {saveSuccess && (
        <div
          className="alert"
          style={{
            marginBottom: '16px',
            background: '#ecfdf5',
            border: '1px solid #a7f3d0',
            color: '#065f46',
          }}
        >
          <CheckCircle2 size={18} />
          <span>{saveSuccess}</span>
        </div>
      )}

      {/* Filter tabs */}
      <div style={{ display: 'flex', gap: '8px', marginBottom: '18px' }}>
        {[
          { id: 'pending_grade', label: `Chờ chấm (${pendingCount})` },
          { id: 'graded', label: 'Đã chấm' },
          { id: '', label: 'Tất cả' },
        ].map((tab) => (
          <button
            key={tab.id}
            onClick={() => setStatusFilter(tab.id)}
            className={`btn btn-sm ${statusFilter === tab.id ? 'btn-primary' : 'btn-secondary'}`}
          >
            {tab.label}
          </button>
        ))}
      </div>

      {/* 2-Column Workspace */}
      {loading && items.length === 0 ? (
        <div className="card" style={{ padding: '60px', textAlign: 'center', color: 'var(--text-muted)' }}>
          <RefreshCw size={28} className="spin" style={{ marginBottom: '10px', color: '#059669' }} />
          <p style={{ fontWeight: 600 }}>Đang tải danh sách bài nộp...</p>
        </div>
      ) : items.length === 0 ? (
        <div className="card" style={{ padding: '60px', textAlign: 'center' }}>
          <Mic size={44} style={{ color: 'var(--text-dim)', opacity: 0.5, marginBottom: '12px' }} />
          <h3 style={{ margin: '0 0 6px', fontSize: '1.05rem', fontWeight: 700 }}>
            {statusFilter === 'pending_grade' ? 'Không còn bài nói nào chờ chấm' : 'Chưa có bài nộp nào'}
          </h3>
          <p style={{ color: 'var(--text-muted)', fontSize: '0.88rem', margin: 0 }}>
            Khi sinh viên thu âm và nộp bài Nói theo tình huống trên app, bài sẽ hiển thị tại đây.
          </p>
        </div>
      ) : (
        <div style={{ display: 'grid', gridTemplateColumns: '340px 1fr', gap: '20px', alignItems: 'start' }}>
          {/* Cột trái: Danh sách bài nộp */}
          <div className="card" style={{ padding: '12px', display: 'flex', flexDirection: 'column', gap: '8px', maxHeight: '72vh', overflowY: 'auto' }}>
            {items.map((item) => {
              const active = selected?.id === item.id;
              const isGraded = item.status === 'graded';
              return (
                <div
                  key={item.id}
                  onClick={() => selectItem(item)}
                  style={{
                    padding: '12px',
                    borderRadius: '12px',
                    cursor: 'pointer',
                    border: active ? '2px solid #059669' : '1px solid var(--border)',
                    background: active ? '#ecfdf5' : '#ffffff',
                    transition: 'all 0.15s',
                  }}
                >
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '6px', marginBottom: '4px' }}>
                    <span style={{ fontWeight: 800, fontSize: '0.88rem', color: 'var(--text-main)' }}>
                      {item.studentName || item.studentEmail}
                    </span>
                    <span
                      className="badge"
                      style={
                        isGraded
                          ? { background: '#ecfdf5', color: '#047857', fontSize: '0.7rem' }
                          : { background: '#fef3c7', color: '#b45309', fontSize: '0.7rem' }
                      }
                    >
                      {isGraded ? `✓ ${item.overallScore}%` : 'Chờ chấm'}
                    </span>
                  </div>
                  <div style={{ fontSize: '0.8rem', fontWeight: 600, color: 'var(--text-muted)', marginBottom: '4px' }}>
                    {item.exerciseTitleVi || item.exerciseTitle}
                  </div>
                  <div style={{ fontSize: '0.73rem', color: 'var(--text-dim)', display: 'flex', justifyContent: 'space-between' }}>
                    <span>⏱ {item.durationSec}s</span>
                    <span>{new Date(item.createdAt).toLocaleString('vi-VN')}</span>
                  </div>
                </div>
              );
            })}
          </div>

          {/* Cột phải: Không gian nghe & chấm Rubric */}
          {selected && (
            <div className="card" style={{ padding: '20px', display: 'flex', flexDirection: 'column', gap: '16px' }}>
              {/* Thông tin sinh viên + Đề bài */}
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', flexWrap: 'wrap', gap: '10px', borderBottom: '1px solid var(--border)', paddingBottom: '12px' }}>
                <div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '4px' }}>
                    <User size={16} color="#059669" />
                    <strong style={{ fontSize: '1rem' }}>{selected.studentName}</strong>
                    <span style={{ fontSize: '0.82rem', color: 'var(--text-muted)' }}>({selected.studentEmail})</span>
                  </div>
                  <div style={{ fontSize: '0.82rem', color: 'var(--text-muted)' }}>
                    {selected.topicTitle ? `${selected.topicTitle} → ` : ''}
                    <strong>{selected.exerciseTitleVi || selected.exerciseTitle}</strong>
                  </div>
                </div>
                <div style={{ display: 'inline-flex', alignItems: 'center', gap: '6px', fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                  <Clock size={14} />
                  <span>Nộp lúc {new Date(selected.createdAt).toLocaleString('vi-VN')}</span>
                </div>
              </div>

              {/* Đề bài tình huống */}
              {selected.scenario && (
                <div style={{ background: '#f8fafc', padding: '12px 14px', borderRadius: '10px', border: '1px solid var(--border)' }}>
                  <div style={{ fontSize: '0.75rem', fontWeight: 800, color: '#0e7490', marginBottom: '4px' }}>
                    ĐỀ BÀI TÌNH HUỐNG
                  </div>
                  <div style={{ fontSize: '0.9rem', fontWeight: 700, color: 'var(--text-main)' }}>
                    {selected.scenario}
                  </div>
                  {selected.scenarioVi && (
                    <div style={{ fontSize: '0.82rem', color: 'var(--text-muted)', marginTop: '4px' }}>
                      {selected.scenarioVi}
                    </div>
                  )}
                </div>
              )}

              {/* Trình phát Audio thật từ R2 */}
              <div style={{ background: '#f0fdf4', padding: '14px', borderRadius: '12px', border: '1px solid #bbf7d0' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '8px' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '6px', fontWeight: 800, fontSize: '0.85rem', color: '#065f46' }}>
                    <Volume2 size={16} />
                    <span>Bản ghi âm của sinh viên ({selected.durationSec}s)</span>
                  </div>
                  <div style={{ display: 'flex', gap: '6px' }}>
                    {[0.75, 1.0, 1.25].map((rate) => (
                      <button
                        key={rate}
                        type="button"
                        onClick={() => setPlaybackRate(rate)}
                        className={`btn btn-sm ${playbackRate === rate ? 'btn-primary' : 'btn-secondary'}`}
                        style={{ padding: '2px 8px', fontSize: '0.73rem' }}
                      >
                        {rate}x
                      </button>
                    ))}
                  </div>
                </div>
                <audio
                  ref={audioRef}
                  key={selected.audioUrl}
                  controls
                  src={resolveMediaUrl(selected.audioUrl)}
                  style={{ width: '100%' }}
                />
              </div>

              {/* Bản gỡ băng tự động STT (hỗ trợ giảng viên chấm nhanh) */}
              <div style={{ background: '#faf5ff', padding: '12px 14px', borderRadius: '10px', border: '1px solid #e9d5ff' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '6px', fontSize: '0.76rem', fontWeight: 800, color: '#6b21a8', marginBottom: '4px' }}>
                  <Sparkles size={14} />
                  <span>GỢI Ý GỠ BĂNG TỰ ĐỘNG (STT)</span>
                </div>
                <div style={{ fontSize: '0.88rem', color: 'var(--text-main)', lineHeight: 1.5 }}>
                  {selected.autoTranscript || '(Không nhận diện được chữ — giảng viên nghe trực tiếp audio ở trên)'}
                </div>
                {selected.detectedKeywords?.length > 0 && (
                  <div style={{ display: 'flex', gap: '6px', flexWrap: 'wrap', marginTop: '8px' }}>
                    {selected.detectedKeywords.map((kw) => (
                      <span
                        key={kw}
                        className="badge"
                        style={{ background: '#ecfdf5', color: '#047857', fontSize: '0.72rem' }}
                      >
                        ✓ {kw}
                      </span>
                    ))}
                  </div>
                )}
              </div>

              {/* Form chấm Rubric 4 tiêu chí */}
              <form onSubmit={handleSaveGrade} style={{ display: 'flex', flexDirection: 'column', gap: '14px' }}>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '14px' }}>
                  {[
                    { key: 'content', label: '🎯 Nội dung & Đúng tình huống (30%)' },
                    { key: 'vocab', label: '📚 Từ vựng chuyên ngành (25%)' },
                    { key: 'grammar', label: '✏️ Ngữ pháp & Mạch lạc (20%)' },
                    { key: 'pronunciation', label: '🗣️ Phát âm & Độ trôi chảy (25%)' },
                  ].map((c) => (
                    <div key={c.key} style={{ background: '#f8fafc', padding: '10px 12px', borderRadius: '10px', border: '1px solid var(--border)' }}>
                      <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '0.82rem', fontWeight: 700, marginBottom: '6px' }}>
                        <span>{c.label}</span>
                        <strong style={{ color: 'var(--primary)' }}>{rubric[c.key]}%</strong>
                      </div>
                      <input
                        type="range"
                        min="0"
                        max="100"
                        step="5"
                        value={rubric[c.key]}
                        onChange={(e) =>
                          setRubric((prev) => ({ ...prev, [c.key]: Number(e.target.value) }))
                        }
                        style={{ width: '100%', accentColor: '#059669' }}
                      />
                    </div>
                  ))}
                </div>

                {/* Điểm tổng kết tự động */}
                <div
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    padding: '12px 16px',
                    borderRadius: '12px',
                    background: isPassed ? '#ecfdf5' : '#fff7ed',
                    border: `1.5px solid ${isPassed ? '#6ee7b7' : '#fdba74'}`,
                  }}
                >
                  <span style={{ fontWeight: 800, fontSize: '0.92rem', color: isPassed ? '#065f46' : '#9a3412' }}>
                    Điểm tổng kết (Rubric):
                  </span>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
                    <strong style={{ fontSize: '1.35rem', color: isPassed ? '#059669' : '#ea580c' }}>
                      {computedScore}%
                    </strong>
                    <span
                      className="badge"
                      style={{
                        background: isPassed ? '#059669' : '#ea580c',
                        color: 'white',
                      }}
                    >
                      {isPassed ? 'Đạt (≥ 60%)' : 'Cần luyện thêm'}
                    </span>
                  </div>
                </div>

                {/* Góp ý nhanh + Ô nhận xét */}
                <div>
                  <label className="form-label" style={{ marginBottom: '6px' }}>
                    Nhận xét &amp; Góp ý của Giảng viên
                  </label>
                  <div style={{ display: 'flex', gap: '6px', flexWrap: 'wrap', marginBottom: '8px' }}>
                    {QUICK_COMMENTS.map((txt, idx) => (
                      <button
                        key={idx}
                        type="button"
                        onClick={() => setFeedback((prev) => (prev ? `${prev} ${txt}` : txt))}
                        className="btn btn-secondary btn-sm"
                        style={{ fontSize: '0.73rem', padding: '4px 9px' }}
                      >
                        + {txt.slice(0, 34)}...
                      </button>
                    ))}
                  </div>
                  <textarea
                    rows={3}
                    value={feedback}
                    onChange={(e) => setFeedback(e.target.value)}
                    placeholder="Nhập góp ý chuyên môn giúp sinh viên cải thiện phát âm, từ vựng và cách diễn đạt..."
                    className="form-control"
                    required
                  />
                </div>

                <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
                  <button type="submit" className="btn btn-primary" disabled={saving}>
                    <Send size={16} />
                    <span>{saving ? 'Đang lưu...' : 'Lưu & Gửi kết quả cho sinh viên'}</span>
                  </button>
                </div>
              </form>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
