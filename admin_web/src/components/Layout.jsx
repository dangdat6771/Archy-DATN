import React from 'react';
import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import {
  LayoutDashboard,
  Users,
  BookOpen,
  FileCheck2,
  Settings,
  LogOut,
  AlertTriangle,
  Building2,
  Sparkles,
  FolderGit2,
  MessageSquareText,
  Layers,
  Zap,
  ShieldCheck,
  ClipboardCheck,
  GraduationCap,
  Mic,
} from 'lucide-react';
import { useAuth } from '../core/auth/AuthContext';

export default function Layout() {
  const { user, logout, mustChangePassword, isAdmin, isLecturer } = useAuth();
  const navigate = useNavigate();

  async function handleLogout() {
    await logout();
    navigate('/login');
  }

  // Phân tách quyền hạn tuyệt đối (Separation of Duties)
  const navItems = isLecturer
    ? [
        { to: '/', label: 'Tổng quan', icon: LayoutDashboard },
        { to: '/topics', label: 'Quản lý chủ đề', icon: BookOpen },
        { to: '/lessons', label: 'Quản lý bài học', icon: FileCheck2 },
        { to: '/practice', label: 'Phương pháp & Bài tập', icon: Layers },
        { to: '/challenge-bank', label: 'Ngân hàng Thi vượt', icon: Zap },
        { to: '/speaking-grading', label: 'Chấm bài Nói', icon: Mic },
        { to: '/review-queue', label: 'Kiểm duyệt nội dung', icon: ClipboardCheck },
        { to: '/resources', label: 'Thư viện tài nguyên', icon: FolderGit2 },
        { to: '/feedback', label: 'Phản hồi sinh viên', icon: MessageSquareText },
        { to: '/settings', label: 'Tài khoản cá nhân', icon: Settings },
      ]
    : [
        { to: '/', label: 'Tổng quan', icon: LayoutDashboard },
        { to: '/users', label: 'Quản lý tài khoản', icon: Users },
        { to: '/ai-services', label: 'AI & Dịch vụ', icon: Sparkles },
        { to: '/audit-logs', label: 'Nhật ký kiểm toán', icon: ShieldCheck },
        { to: '/feedback', label: 'Quản lý phản hồi', icon: MessageSquareText },
        { to: '/settings', label: 'Tài khoản cá nhân', icon: Settings },
      ];

  const roleBadgeLabel = isLecturer ? 'Khoa Ngoại ngữ' : 'Quản trị hệ thống';
  const sectionLabel = isLecturer ? 'Biên soạn & Kiểm duyệt' : 'Vận hành & Hạ tầng';
  const topSubtitle = isLecturer
    ? 'Cổng biên soạn & kiểm duyệt học liệu — Khoa Ngoại ngữ'
    : 'Cổng quản trị hệ thống, tài khoản & dịch vụ AI — Admin';

  return (
    <div className="app-container">
      {/* Sidebar Navigation */}
      <aside className="sidebar">
        <div className="sidebar-brand">
          <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
            <div
              style={{
                width: '38px',
                height: '38px',
                borderRadius: '12px',
                background: isLecturer
                  ? 'linear-gradient(135deg, #059669 0%, #10b981 100%)'
                  : 'var(--primary-gradient)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: 'white',
                boxShadow: isLecturer
                  ? '0 4px 12px rgba(16, 185, 129, 0.25)'
                  : '0 4px 12px rgba(79, 70, 229, 0.25)',
              }}
            >
              {isLecturer ? <GraduationCap size={22} /> : <Building2 size={22} />}
            </div>
            <div>
              <span className="sidebar-brand-title">Archy</span>
            </div>
          </div>
          <span
            className="sidebar-brand-badge"
            style={
              isLecturer
                ? {
                    background: '#ecfdf5',
                    color: '#047857',
                    border: '1px solid #a7f3d0',
                  }
                : undefined
            }
          >
            {isLecturer ? 'Faculty' : 'Admin'}
          </span>
        </div>

        <nav className="sidebar-nav">
          <div
            style={{
              padding: '6px 14px',
              fontSize: '0.72rem',
              fontWeight: 800,
              textTransform: 'uppercase',
              letterSpacing: '0.8px',
              color: 'var(--text-dim)',
            }}
          >
            {sectionLabel}
          </div>

          {navItems.map((item) => {
            const Icon = item.icon;
            return (
              <NavLink
                key={item.to}
                to={item.to}
                end={item.to === '/'}
                className={({ isActive }) =>
                  `sidebar-nav-item ${isActive ? 'active' : ''}`
                }
              >
                <Icon size={19} />
                <span>{item.label}</span>
              </NavLink>
            );
          })}
        </nav>

        <div className="sidebar-footer">
          <div
            style={{
              padding: '10px 12px',
              background: isLecturer ? '#ecfdf5' : 'var(--bg-subtle)',
              border: isLecturer ? '1px solid #a7f3d0' : '1px solid var(--border-subtle)',
              borderRadius: 'var(--radius-md)',
              marginBottom: '12px',
              display: 'flex',
              alignItems: 'center',
              gap: '10px',
            }}
          >
            <div
              style={{
                width: '10px',
                height: '10px',
                borderRadius: '50%',
                background: isLecturer ? '#10b981' : 'var(--primary)',
                boxShadow: isLecturer
                  ? '0 0 0 3px rgba(16, 185, 129, 0.2)'
                  : '0 0 0 3px rgba(79, 70, 229, 0.2)',
              }}
            />
            <div
              style={{
                fontSize: '0.775rem',
                color: isLecturer ? '#065f46' : 'var(--text-muted)',
                fontWeight: 700,
              }}
            >
              {roleBadgeLabel}
            </div>
          </div>

          <button
            onClick={handleLogout}
            className="btn btn-secondary btn-sm"
            style={{
              width: '100%',
              justifyContent: 'flex-start',
              color: 'var(--danger)',
              border: '1px solid var(--danger-border)',
              background: 'var(--danger-light)',
            }}
          >
            <LogOut size={16} />
            <span>Đăng xuất</span>
          </button>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="main-content">
        <header className="top-navbar">
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            {isLecturer ? (
              <GraduationCap size={18} color="#059669" />
            ) : (
              <Sparkles size={18} color="var(--accent-amber)" />
            )}
            <span style={{ fontSize: '0.875rem', fontWeight: 600, color: 'var(--text-muted)' }}>
              {topSubtitle}
            </span>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: '16px' }}>
            <div style={{ textAlign: 'right' }}>
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'flex-end', gap: '8px' }}>
                <span
                  className="badge"
                  style={
                    isLecturer
                      ? { backgroundColor: '#ecfdf5', color: '#047857', fontSize: '0.7rem' }
                      : { backgroundColor: 'var(--primary-light)', color: 'var(--primary)', fontSize: '0.7rem' }
                  }
                >
                  {roleBadgeLabel}
                </span>
                <span style={{ fontSize: '0.9rem', fontWeight: 700, color: 'var(--text-main)' }}>
                  {user?.displayName || (isAdmin ? 'Admin' : 'Khoa Ngoại ngữ')}
                </span>
              </div>
              <div style={{ fontSize: '0.775rem', color: 'var(--text-muted)', fontWeight: 500 }}>
                {user?.email}
              </div>
            </div>
            <div
              style={{
                width: '40px',
                height: '40px',
                borderRadius: '12px',
                background: isLecturer
                  ? 'linear-gradient(135deg, #059669 0%, #10b981 100%)'
                  : 'var(--primary-gradient)',
                color: 'white',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontWeight: 800,
                fontSize: '0.95rem',
                boxShadow: '0 4px 12px rgba(79, 70, 229, 0.25)',
              }}
            >
              {user?.displayName ? user.displayName[0].toUpperCase() : 'A'}
            </div>
          </div>
        </header>

        {mustChangePassword && (
          <div
            style={{
              backgroundColor: 'var(--accent-amber-light)',
              borderBottom: '1px solid var(--accent-amber-border)',
              padding: '12px 32px',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              color: 'var(--accent-orange)',
              fontSize: '0.875rem',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
              <AlertTriangle size={18} color="var(--accent-orange)" />
              <span>
                <strong>Cảnh báo bảo mật:</strong> Bạn đang sử dụng mật khẩu tạm thời. Hãy đổi mật khẩu ngay để mở khóa toàn bộ tính năng.
              </span>
            </div>
            <button
              onClick={() => navigate('/settings')}
              className="btn btn-sm"
              style={{ backgroundColor: 'var(--accent-orange)', color: 'white' }}
            >
              Đổi mật khẩu ngay
            </button>
          </div>
        )}

        <main className="page-wrapper">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
