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
} from 'lucide-react';
import { useAuth } from '../core/auth/AuthContext';

export default function Layout() {
  const { user, logout, mustChangePassword } = useAuth();
  const navigate = useNavigate();

  async function handleLogout() {
    await logout();
    navigate('/login');
  }

  const navItems = [
    { to: '/', label: 'Tổng quan', icon: LayoutDashboard },
    { to: '/users', label: 'Tài khoản', icon: Users },
    { to: '/topics', label: 'Chủ đề học', icon: BookOpen },
    { to: '/exercises', label: 'Bài học & bài tập', icon: FileCheck2 },
    { to: '/settings', label: 'Cài đặt tài khoản', icon: Settings },
  ];

  return (
    <div className="app-container">
      {/* Sidebar Navigation */}
      <aside className="sidebar">
        <div className="sidebar-brand">
          <span className="sidebar-brand-title">Archy</span>
          <span className="sidebar-brand-badge">Admin</span>
        </div>

        <nav className="sidebar-nav">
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
                <Icon size={18} />
                <span>{item.label}</span>
              </NavLink>
            );
          })}
        </nav>

        <div className="sidebar-footer">
          <button
            onClick={handleLogout}
            className="btn btn-secondary btn-sm"
            style={{ width: '100%', justifyContent: 'flex-start', color: '#ef4444' }}
          >
            <LogOut size={16} />
            <span>Đăng xuất</span>
          </button>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="main-content">
        <header className="top-navbar">
          <div>
            <span style={{ fontSize: '0.875rem', color: 'var(--text-muted)' }}>
              Cổng quản trị học liệu tiếng Anh Kiến trúc
            </span>
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: '16px' }}>
            <div style={{ textAlign: 'right' }}>
              <div style={{ fontSize: '0.875rem', fontWeight: 600 }}>
                {user?.displayName || 'Admin'}
              </div>
              <div style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                {user?.email}
              </div>
            </div>
            <div
              style={{
                width: '36px',
                height: '36px',
                borderRadius: '50%',
                background: 'var(--primary)',
                color: 'white',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontWeight: 700,
                fontSize: '0.875rem',
              }}
            >
              {user?.displayName ? user.displayName[0].toUpperCase() : 'A'}
            </div>
          </div>
        </header>

        {mustChangePassword && (
          <div
            style={{
              backgroundColor: '#fffbeb',
              borderBottom: '1px solid #fde68a',
              padding: '12px 32px',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              color: '#92400e',
              fontSize: '0.875rem',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <AlertTriangle size={18} color="#d97706" />
              <span>
                <strong>Cảnh báo bảo mật:</strong> Bạn đang sử dụng mật khẩu tạm thời. Hãy đổi mật khẩu ngay để mở khóa toàn bộ tính năng quản trị.
              </span>
            </div>
            <button
              onClick={() => navigate('/settings')}
              className="btn btn-sm"
              style={{ backgroundColor: '#d97706', color: 'white' }}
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
