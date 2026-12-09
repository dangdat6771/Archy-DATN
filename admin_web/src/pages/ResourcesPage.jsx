import React, { useState, useEffect } from 'react';
import {
  FolderGit2,
  UploadCloud,
  Image as ImageIcon,
  Music,
  Copy,
  Check,
  RefreshCw,
  ExternalLink,
  Trash2,
  AlertCircle,
  CheckCircle2,
  Cloud,
  FileCheck,
  Search,
  Filter,
  Play,
  Pause,
  Layers,
  Sparkles,
  Info,
} from 'lucide-react';
import { api } from '../core/api/client';

export default function ResourcesPage() {
  const [r2Status, setR2Status] = useState(null);
  const [loading, setLoading] = useState(true);
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState(null);
  const [success, setSuccess] = useState(null);
  const [copiedKey, setCopiedKey] = useState(null);

  // Danh sách tài nguyên thật đã tải lên (lưu trong phiên/localStorage, loại bỏ toàn bộ ảnh mẫu cũ)
  const [resources, setResources] = useState(() => {
    try {
      const saved = localStorage.getItem('archy_admin_resources');
      if (!saved) return [];
      const parsed = JSON.parse(saved);
      if (!Array.isArray(parsed)) return [];
      return parsed.filter(
        (item) =>
          item?.key !== 'images/sample-facade-concept.jpg' &&
          item?.key !== 'images/structural-framing-diagram.png'
      );
    } catch {
      return [];
    }
  });

  const [filterType, setFilterType] = useState('');
  const [searchQuery, setSearchQuery] = useState('');
  const [playingAudioUrl, setPlayingAudioUrl] = useState(null);
  const [audioPlayer, setAudioPlayer] = useState(null);

  // Khởi tạo audio player
  useEffect(() => {
    const audio = new Audio();
    audio.onended = () => setPlayingAudioUrl(null);
    setAudioPlayer(audio);

    return () => {
      audio.pause();
    };
  }, []);

  // Lưu danh sách resources vào localStorage
  useEffect(() => {
    try {
      localStorage.setItem('archy_admin_resources', JSON.stringify(resources));
    } catch {
      // Bỏ qua lỗi quota
    }
  }, [resources]);

  // Lấy trạng thái Cloudflare R2 từ backend
  async function fetchR2Status() {
    try {
      setLoading(true);
      setError(null);
      const res = await api.get('/admin/uploads/status');
      setR2Status(res?.data || null);
    } catch (err) {
      setError(err.message || 'Không thể lấy trạng thái kết nối Cloudflare R2');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchR2Status();
  }, []);

  // Xử lý upload file mới lên R2
  async function handleFileUpload(e) {
    const file = e.target.files?.[0];
    if (!file) return;

    try {
      setUploading(true);
      setError(null);

      const formData = new FormData();
      formData.append('file', file);

      const res = await api.upload('/admin/uploads', formData);
      const uploadedData = res?.data;

      if (uploadedData) {
        setResources((prev) => [uploadedData, ...prev]);
        setSuccess(`Tải lên Cloudflare R2 thành công: ${uploadedData.originalFilename}`);
        setTimeout(() => setSuccess(null), 4000);
      }
    } catch (err) {
      setError(err.message || 'Lỗi khi tải file lên Cloudflare R2');
    } finally {
      setUploading(false);
      // Reset input value
      e.target.value = '';
    }
  }

  // Copy URL vào clipboard
  function handleCopyUrl(url, key) {
    navigator.clipboard.writeText(url);
    setCopiedKey(key);
    setTimeout(() => setCopiedKey(null), 2500);
  }

  // Nghe thử file audio
  function toggleAudio(url) {
    if (!audioPlayer) return;

    if (playingAudioUrl === url) {
      audioPlayer.pause();
      setPlayingAudioUrl(null);
    } else {
      audioPlayer.pause();
      audioPlayer.src = url;
      audioPlayer.play().catch(() => {
        setError('Không thể phát file âm thanh này.');
        setPlayingAudioUrl(null);
      });
      setPlayingAudioUrl(url);
    }
  }

  // Xóa file khỏi danh sách quản lý
  function handleRemoveResource(key) {
    setResources((prev) => prev.filter((r) => r.key !== key));
  }

  // Lọc tài nguyên
  const filteredResources = resources.filter((item) => {
    if (filterType && item.category !== filterType) return false;
    if (!searchQuery) return true;
    const q = searchQuery.toLowerCase();
    return (
      (item.originalFilename && item.originalFilename.toLowerCase().includes(q)) ||
      (item.key && item.key.toLowerCase().includes(q))
    );
  });

  const stats = {
    total: resources.length,
    images: resources.filter((r) => r.category === 'image').length,
    audio: resources.filter((r) => r.category === 'audio').length,
  };

  return (
    <div>
      {/* Header trang */}
      <div className="page-header">
        <div>
          <h1 className="page-title">
            <FolderGit2 size={28} color="var(--primary)" />
            <span>Thư viện Tài nguyên Media</span>
          </h1>
          <p className="page-subtitle">
            Quản lý tập trung hình ảnh kiến trúc và file âm thanh bài học lưu trữ trên đám mây Cloudflare R2.
          </p>
        </div>

        <label className="btn btn-primary" style={{ cursor: 'pointer' }}>
          <UploadCloud size={18} />
          <span>{uploading ? 'Đang tải lên R2...' : 'Tải file mới lên R2'}</span>
          <input
            type="file"
            accept="image/jpeg,image/png,image/webp,image/svg+xml,audio/mpeg,audio/mp3,audio/wav"
            onChange={handleFileUpload}
            style={{ display: 'none' }}
            disabled={uploading}
          />
        </label>
      </div>

      {/* Thông báo thành công / lỗi */}
      {success && (
        <div className="alert alert-success">
          <CheckCircle2 size={18} />
          <span>{success}</span>
        </div>
      )}

      {error && (
        <div className="alert alert-error">
          <AlertCircle size={18} />
          <span>{error}</span>
        </div>
      )}

      {/* Thẻ trạng thái kết nối Cloudflare R2 */}
      <div
        className="card"
        style={{
          padding: '20px 24px',
          marginBottom: '24px',
          background: 'linear-gradient(135deg, rgba(79, 70, 229, 0.04) 0%, rgba(6, 182, 212, 0.04) 100%)',
          border: '1.5px solid var(--primary-border)',
          borderRadius: 'var(--radius-xl)',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '16px' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '14px' }}>
            <div
              style={{
                width: '46px',
                height: '46px',
                borderRadius: '14px',
                background: 'var(--primary-gradient)',
                color: 'white',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                boxShadow: '0 4px 14px rgba(79, 70, 229, 0.25)',
              }}
            >
              <Cloud size={24} />
            </div>

            <div>
              <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '4px' }}>
                <span style={{ fontSize: '1.05rem', fontWeight: 800, color: 'var(--text-main)' }}>
                  Cloudflare R2 Object Storage
                </span>
                {r2Status?.configured ? (
                  <span className="badge badge-published" style={{ fontSize: '0.725rem' }}>
                    <CheckCircle2 size={12} />
                    Sẵn sàng kết nối
                  </span>
                ) : (
                  <span className="badge badge-draft" style={{ fontSize: '0.725rem' }}>
                    Chưa cấu hình .env
                  </span>
                )}
              </div>
              <div style={{ fontSize: '0.825rem', color: 'var(--text-muted)' }}>
                Bucket: <strong>{r2Status?.bucketName || 'archy-media'}</strong> • Giới hạn: Ảnh $\le$ 5MB, Audio $\le$ 10MB
              </div>
            </div>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            <button
              onClick={fetchR2Status}
              className="btn btn-secondary btn-sm"
              disabled={loading}
              title="Kiểm tra trạng thái kết nối"
            >
              <RefreshCw size={14} className={loading ? 'spin' : ''} />
              <span>Kiểm tra R2</span>
            </button>
          </div>
        </div>
      </div>

      {/* Thẻ thống kê tài nguyên */}
      <div className="stats-grid">
        <div className="stat-card">
          <div className="stat-icon">
            <Layers size={26} />
          </div>
          <div>
            <div className="stat-label">Tổng số tài nguyên</div>
            <div className="stat-value">{stats.total}</div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon" style={{ background: 'var(--accent-amber-light)', color: 'var(--accent-orange)' }}>
            <ImageIcon size={26} />
          </div>
          <div>
            <div className="stat-label">Hình ảnh Kiến trúc</div>
            <div className="stat-value">{stats.images}</div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon" style={{ background: 'var(--accent-sky-light)', color: 'var(--accent-sky)' }}>
            <Music size={26} />
          </div>
          <div>
            <div className="stat-label">Tệp Âm thanh (Audio)</div>
            <div className="stat-value">{stats.audio}</div>
          </div>
        </div>
      </div>

      {/* Thanh bộ lọc & tìm kiếm */}
      <div className="card" style={{ marginBottom: '24px', padding: '16px 20px' }}>
        <div className="filter-bar" style={{ margin: 0 }}>
          <div className="filter-group">
            <div className="search-input-wrapper">
              <Search size={18} />
              <input
                type="text"
                placeholder="Tìm tên file, định dạng..."
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                className="form-control"
              />
            </div>

            <select
              value={filterType}
              onChange={(e) => setFilterType(e.target.value)}
              className="form-control"
              style={{ width: '180px' }}
            >
              <option value="">Tất cả định dạng</option>
              <option value="image">Hình ảnh (JPG, PNG, WEBP)</option>
              <option value="audio">Âm thanh (MP3, WAV)</option>
            </select>
          </div>

          <div style={{ fontSize: '0.85rem', color: 'var(--text-muted)', fontWeight: 600 }}>
            Hiển thị {filteredResources.length} tệp
          </div>
        </div>
      </div>

      {/* Danh sách tài nguyên dạng Card Gallery */}
      {filteredResources.length === 0 ? (
        <div className="card" style={{ padding: '60px', textAlign: 'center' }}>
          <FolderGit2 size={48} style={{ marginBottom: '16px', color: 'var(--text-dim)', opacity: 0.6 }} />
          <h3 style={{ fontSize: '1.15rem', fontWeight: 700, color: 'var(--text-main)', marginBottom: '6px' }}>
            Chưa có tài nguyên nào phù hợp
          </h3>
          <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem', marginBottom: '20px' }}>
            Hãy kéo thả hoặc tải lên hình ảnh kiến trúc hoặc file âm thanh MP3 đầu tiên!
          </p>
        </div>
      ) : (
        <div
          style={{
            display: 'grid',
            gridTemplateColumns: 'repeat(auto-fill, minmax(320px, 1fr))',
            gap: '24px',
          }}
        >
          {filteredResources.map((item) => {
            const isImage = item.category === 'image';
            const isCopied = copiedKey === item.key;
            const isPlaying = playingAudioUrl === item.url;
            const sizeKB = item.sizeBytes ? (item.sizeBytes / 1024).toFixed(1) : 0;

            return (
              <div
                key={item.key}
                className="card"
                style={{
                  display: 'flex',
                  flexDirection: 'column',
                  borderRadius: 'var(--radius-xl)',
                  overflow: 'hidden',
                  position: 'relative',
                }}
              >
                {/* Khu vực xem trước (Image Preview hoặc Audio Card) */}
                <div
                  style={{
                    height: '180px',
                    backgroundColor: 'var(--bg-subtle)',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    position: 'relative',
                    overflow: 'hidden',
                  }}
                >
                  {isImage ? (
                    <img
                      src={item.url}
                      alt={item.originalFilename}
                      style={{
                        width: '100%',
                        height: '100%',
                        objectFit: 'cover',
                        transition: 'transform 0.3s ease',
                      }}
                      onError={(e) => {
                        e.target.style.display = 'none';
                      }}
                    />
                  ) : (
                    <div
                      style={{
                        display: 'flex',
                        flexDirection: 'column',
                        alignItems: 'center',
                        justifyContent: 'center',
                        gap: '12px',
                        width: '100%',
                        height: '100%',
                        background: 'linear-gradient(135deg, #e0f2fe 0%, #ede9fe 100%)',
                      }}
                    >
                      <div
                        style={{
                          width: '54px',
                          height: '54px',
                          borderRadius: '50%',
                          background: 'white',
                          color: 'var(--accent-sky)',
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          boxShadow: 'var(--shadow-md)',
                        }}
                      >
                        <Music size={26} />
                      </div>

                      <button
                        onClick={() => toggleAudio(item.url)}
                        className="btn btn-primary btn-sm"
                        style={{ borderRadius: 'var(--radius-full)', padding: '6px 16px' }}
                      >
                        {isPlaying ? <Pause size={14} /> : <Play size={14} />}
                        <span>{isPlaying ? 'Tạm dừng' : 'Nghe thử audio'}</span>
                      </button>
                    </div>
                  )}

                  {/* Badge category trên ảnh */}
                  <div style={{ position: 'absolute', top: '12px', left: '12px' }}>
                    {isImage ? (
                      <span className="badge" style={{ backgroundColor: 'rgba(255, 255, 255, 0.9)', color: 'var(--accent-orange)' }}>
                        <ImageIcon size={12} />
                        Hình ảnh
                      </span>
                    ) : (
                      <span className="badge" style={{ backgroundColor: 'rgba(255, 255, 255, 0.9)', color: 'var(--accent-sky)' }}>
                        <Music size={12} />
                        Âm thanh
                      </span>
                    )}
                  </div>
                </div>

                {/* Thông tin chi tiết */}
                <div style={{ padding: '20px', flex: 1, display: 'flex', flexDirection: 'column' }}>
                  <div
                    style={{
                      fontWeight: 700,
                      fontSize: '0.95rem',
                      color: 'var(--text-main)',
                      marginBottom: '6px',
                      whiteSpace: 'nowrap',
                      overflow: 'hidden',
                      textOverflow: 'ellipsis',
                    }}
                    title={item.originalFilename}
                  >
                    {item.originalFilename || item.key}
                  </div>

                  <div
                    style={{
                      fontSize: '0.75rem',
                      fontFamily: 'monospace',
                      color: 'var(--text-dim)',
                      background: 'var(--bg-subtle)',
                      padding: '4px 8px',
                      borderRadius: '6px',
                      marginBottom: '14px',
                      whiteSpace: 'nowrap',
                      overflow: 'hidden',
                      textOverflow: 'ellipsis',
                    }}
                  >
                    {item.key}
                  </div>

                  <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)', marginBottom: '18px' }}>
                    Dung lượng: <strong>{sizeKB} KB</strong> • MIME: <code>{item.mimeType}</code>
                  </div>

                  {/* Hành động */}
                  <div
                    style={{
                      paddingTop: '14px',
                      borderTop: '1px solid var(--border-subtle)',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      gap: '8px',
                      marginTop: 'auto',
                    }}
                  >
                    <button
                      onClick={() => handleCopyUrl(item.url, item.key)}
                      className="btn btn-secondary btn-sm"
                      style={{
                        flex: 1,
                        color: isCopied ? 'var(--success)' : 'var(--primary)',
                        borderColor: isCopied ? 'var(--success-border)' : 'var(--border)',
                        background: isCopied ? 'var(--success-light)' : 'white',
                      }}
                    >
                      {isCopied ? <Check size={14} /> : <Copy size={14} />}
                      <span>{isCopied ? 'Đã sao chép link' : 'Sao chép link'}</span>
                    </button>

                    <a
                      href={item.url}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="btn btn-secondary btn-sm btn-icon"
                      title="Mở trong tab mới"
                    >
                      <ExternalLink size={15} />
                    </a>

                    <button
                      onClick={() => handleRemoveResource(item.key)}
                      className="btn btn-secondary btn-sm btn-icon"
                      style={{ color: 'var(--danger)' }}
                      title="Gỡ khỏi danh sách"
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
    </div>
  );
}
