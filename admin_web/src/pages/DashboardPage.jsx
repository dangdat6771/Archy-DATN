import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  Users,
  BookOpen,
  FileCheck2,
  ArrowRight,
  PlusCircle,
  LayoutDashboard,
  Sparkles,
  ShieldCheck,
  ClipboardCheck,
  GraduationCap,
} from 'lucide-react';
import { api } from '../core/api/client';
import { useAuth } from '../core/auth/AuthContext';

export default function DashboardPage() {
  const { isAdmin, isLecturer } = useAuth();
  const [stats, setStats] = useState({
    totalUsers: 0,
    totalStudents: 0,
    totalLecturers: 0,
    totalAdmins: 0,
    totalTopics: 0,
    publishedTopics: 0,
    totalLessons: 0,
    publishedLessons: 0,
    totalExercises: 0,
    publishedExercises: 0,
    pendingReviewCount: 0,
    auditLogs24h: 0,
  });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    async function fetchStats() {
      try {
        setLoading(true);
        const res = await api.get('/admin/governance/overview-stats');
        const d = res?.data;
        if (d) {
          setStats({
            totalUsers: d.users?.total ?? d.totalUsers ?? 0,
            totalStudents: d.users?.student ?? d.totalStudents ?? 0,
            totalLecturers: d.users?.lecturer ?? d.totalLecturers ?? 0,
            totalAdmins: d.users?.admin ?? d.totalAdmins ?? 0,
            totalTopics: d.content?.topicsTotal ?? d.totalTopics ?? 0,
            publishedTopics: d.content?.topicsPublished ?? d.publishedTopics ?? 0,
            totalLessons: d.content?.lessonsTotal ?? d.totalLessons ?? 0,
            publishedLessons: d.content?.lessonsPublished ?? d.publishedLessons ?? 0,
            totalExercises: d.content?.exercisesTotal ?? d.totalExercises ?? 0,
            publishedExercises: d.content?.exercisesPublished ?? d.publishedExercises ?? 0,
            pendingReviewCount: d.content?.pendingReviewCount ?? d.pendingReviewCount ?? 0,
            auditLogs24h: d.activity?.auditLogsCount ?? d.auditLogs24h ?? 0,
          });
        }
      } catch (err) {
        setError(err.message || 'Không thể tải số liệu tổng quan');
      } finally {
        setLoading(false);
      }
    }

    fetchStats();
  }, []);

  return (
    <div>
      <div className="page-header">
        <div>
          <h1 className="page-title">
            <LayoutDashboard size={28} color={isLecturer ? '#059669' : 'var(--primary)'} />
            <span>
              {isLecturer ? 'Tổng quan Học liệu — Khoa Ngoại ngữ' : 'Tổng quan Hệ thống — Quản trị viên'}
            </span>
          </h1>
          <p className="page-subtitle">
            {isLecturer
              ? 'Theo dõi tiến độ biên soạn, kiểm duyệt và xuất bản học liệu tiếng Anh chuyên ngành Kiến trúc.'
              : 'Giám sát tài khoản người dùng, dịch vụ AI và nhật ký bảo mật hệ thống Archy.'}
          </p>
        </div>
      </div>

      {error && (
        <div className="alert alert-error">
          <span>{error}</span>
        </div>
      )}

      {/* Thẻ thống kê */}
      <div className="stats-grid">
        {isLecturer ? (
          <>
            <div className="stat-card">
              <div className="stat-icon emerald">
                <BookOpen size={26} />
              </div>
              <div>
                <div className="stat-label">Chủ đề đã công bố</div>
                <div className="stat-value">
                  {loading ? '...' : `${stats.publishedTopics} / ${stats.totalTopics}`}
                </div>
              </div>
            </div>

            <div className="stat-card">
              <div className="stat-icon">
                <GraduationCap size={26} />
              </div>
              <div>
                <div className="stat-label">Bài học đã công bố</div>
                <div className="stat-value">
                  {loading ? '...' : `${stats.publishedLessons} / ${stats.totalLessons}`}
                </div>
              </div>
            </div>

            <div className="stat-card">
              <div className="stat-icon amber">
                <FileCheck2 size={26} />
              </div>
              <div>
                <div className="stat-label">Bài tập đã công bố</div>
                <div className="stat-value">
                  {loading ? '...' : `${stats.publishedExercises} / ${stats.totalExercises}`}
                </div>
              </div>
            </div>

            <div className="stat-card">
              <div className="stat-icon violet">
                <ClipboardCheck size={26} />
              </div>
              <div>
                <div className="stat-label">Chờ kiểm duyệt</div>
                <div className="stat-value">{loading ? '...' : stats.pendingReviewCount}</div>
              </div>
            </div>
          </>
        ) : (
          <>
            <div className="stat-card">
              <div className="stat-icon">
                <Users size={26} />
              </div>
              <div>
                <div className="stat-label">Tổng Sinh viên</div>
                <div className="stat-value">{loading ? '...' : stats.totalStudents}</div>
              </div>
            </div>

            <div className="stat-card">
              <div className="stat-icon emerald">
                <BookOpen size={26} />
              </div>
              <div>
                <div className="stat-label">Chủ đề đã công bố</div>
                <div className="stat-value">
                  {loading ? '...' : `${stats.publishedTopics} / ${stats.totalTopics}`}
                </div>
              </div>
            </div>

            <div className="stat-card">
              <div className="stat-icon amber">
                <FileCheck2 size={26} />
              </div>
              <div>
                <div className="stat-label">Bài học / Bài tập công bố</div>
                <div className="stat-value">
                  {loading ? '...' : `${stats.publishedLessons} / ${stats.publishedExercises}`}
                </div>
              </div>
            </div>

            <div className="stat-card">
              <div className="stat-icon violet">
                <GraduationCap size={26} />
              </div>
              <div>
                <div className="stat-label">Khoa NN / Quản trị viên</div>
                <div className="stat-value">
                  {loading ? '...' : `${stats.totalLecturers} / ${stats.totalAdmins}`}
                </div>
              </div>
            </div>
          </>
        )}
      </div>

      {/* Quick Navigation Cards theo đúng phân quyền RBAC */}
      {isAdmin && (
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))', gap: '24px' }}>
          <div className="card">
            <div className="card-header">
              <div className="card-title">
                <Users size={20} color="var(--primary)" />
                <span>Quản lý Tài khoản</span>
              </div>
              <Link to="/users" className="btn btn-secondary btn-sm">
                <span>Mở danh sách</span>
                <ArrowRight size={14} />
              </Link>
            </div>
            <div className="card-body">
              <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem', marginBottom: '20px', lineHeight: 1.5 }}>
                Cấp tài khoản Sinh viên hoặc Khoa Ngoại ngữ, đặt lại mật khẩu tạm thời và khóa/mở khóa tài khoản.
              </p>
              <Link to="/users" className="btn btn-primary btn-sm">
                <PlusCircle size={15} />
                <span>Cấp tài khoản mới</span>
              </Link>
            </div>
          </div>

          <div className="card">
            <div className="card-header">
              <div className="card-title">
                <Sparkles size={20} color="var(--accent-amber)" />
                <span>Dịch vụ AI &amp; Hạn mức</span>
              </div>
              <Link to="/ai-services" className="btn btn-secondary btn-sm">
                <span>Cấu hình</span>
                <ArrowRight size={14} />
              </Link>
            </div>
            <div className="card-body">
              <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem', marginBottom: '20px', lineHeight: 1.5 }}>
                Kiểm tra kết nối Gemini API, bật/tắt tính năng AI trên ứng dụng sinh viên và thử nghiệm chấm điểm nói/STT.
              </p>
              <Link to="/ai-services" className="btn btn-primary btn-sm">
                <span>Quản lý AI &amp; Dịch vụ</span>
              </Link>
            </div>
          </div>

          <div className="card">
            <div className="card-header">
              <div className="card-title">
                <ShieldCheck size={20} color="var(--success)" />
                <span>Nhật ký Kiểm toán ({stats.auditLogs24h} / 24h)</span>
              </div>
              <Link to="/audit-logs" className="btn btn-secondary btn-sm">
                <span>Xem nhật ký</span>
                <ArrowRight size={14} />
              </Link>
            </div>
            <div className="card-body">
              <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem', marginBottom: '20px', lineHeight: 1.5 }}>
                Truy vết minh bạch mọi thao tác nhạy cảm: cấp tài khoản, khóa tài khoản, đổi cấu hình AI và phê duyệt học liệu.
              </p>
              <Link to="/audit-logs" className="btn btn-secondary btn-sm">
                <span>Mở Nhật ký kiểm toán</span>
              </Link>
            </div>
          </div>
        </div>
      )}

      {isLecturer && (
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))', gap: '24px' }}>
          <div className="card">
            <div className="card-header">
              <div className="card-title">
                <BookOpen size={20} color="#059669" />
                <span>Biên soạn Học liệu Kiến trúc</span>
              </div>
              <Link to="/topics" className="btn btn-secondary btn-sm">
                <span>Xem chủ đề</span>
                <ArrowRight size={14} />
              </Link>
            </div>
            <div className="card-body">
              <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem', marginBottom: '20px', lineHeight: 1.5 }}>
                Tạo và chỉnh sửa chủ đề, bài học nghe - nói, ngân hàng câu hỏi Thi vượt và tải lên audio/hình ảnh chuyên ngành.
              </p>
              <div style={{ display: 'flex', gap: '10px', flexWrap: 'wrap' }}>
                <Link to="/topics" className="btn btn-primary btn-sm">
                  <span>Quản lý Chủ đề</span>
                </Link>
                <Link to="/lessons" className="btn btn-secondary btn-sm">
                  <span>Quản lý Bài học</span>
                </Link>
              </div>
            </div>
          </div>

          <div className="card">
            <div className="card-header">
              <div className="card-title">
                <ClipboardCheck size={20} color="var(--primary)" />
                <span>Kiểm duyệt &amp; Công bố Nội dung</span>
              </div>
              <Link to="/review-queue" className="btn btn-secondary btn-sm">
                <span>Hàng chờ duyệt</span>
                <ArrowRight size={14} />
              </Link>
            </div>
            <div className="card-body">
              <p style={{ color: 'var(--text-muted)', fontSize: '0.9rem', marginBottom: '20px', lineHeight: 1.5 }}>
                Kiểm duyệt bài nháp, phê duyệt công bố lên ứng dụng sinh viên, yêu cầu chỉnh sửa hoặc tạm ẩn nội dung chưa đạt chuẩn.
              </p>
              <Link to="/review-queue" className="btn btn-primary btn-sm">
                <span>Mở Hàng chờ kiểm duyệt</span>
              </Link>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
