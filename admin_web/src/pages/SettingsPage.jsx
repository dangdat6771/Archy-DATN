import React, { useState } from 'react';
import {
  Settings,
  Shield,
  KeyRound,
  User,
  CheckCircle,
  AlertCircle,
  AlertTriangle,
  Save,
} from 'lucide-react';
import { useAuth } from '../core/auth/AuthContext';
import { api } from '../core/api/client';

export default function SettingsPage() {
  const { user, changePassword, mustChangePassword } = useAuth();

  // Profile Edit State
  const [displayName, setDisplayName] = useState(user?.displayName || '');
  const [profileSaving, setProfileSaving] = useState(false);
  const [profileSuccess, setProfileSuccess] = useState(null);
  const [profileError, setProfileError] = useState(null);

  // Password Change State
  const [passwordData, setPasswordData] = useState({
    currentPassword: '',
    newPassword: '',
    confirmPassword: '',
  });
  const [passwordSaving, setPasswordSaving] = useState(false);
  const [passwordSuccess, setPasswordSuccess] = useState(null);
  const [passwordError, setPasswordError] = useState(null);

  // Handle Profile Update
  async function handleProfileSubmit(e) {
    e.preventDefault();
    if (!displayName.trim()) {
      setProfileError('Tên hiển thị không được để trống');
      return;
    }

    try {
      setProfileSaving(true);
      setProfileError(null);
      await api.patch('/auth/me', { displayName: displayName.trim() });
      setProfileSuccess('Cập nhật tên hiển thị thành công!');
      setTimeout(() => setProfileSuccess(null), 4000);
    } catch (err) {
      setProfileError(err.message || 'Lỗi khi cập nhật thông tin cá nhân');
    } finally {
      setProfileSaving(false);
    }
  }

  // Handle Password Change
  async function handlePasswordSubmit(e) {
    e.preventDefault();
    setPassError(null);
    setPasswordSuccess(null);

    const { currentPassword, newPassword, confirmPassword } = passwordData;

    if (!currentPassword) {
      setPasswordError('Vui lòng nhập mật khẩu hiện tại');
      return;
    }

    if (newPassword.length < 8) {
      setPasswordError('Mật khẩu mới phải có độ dài tối thiểu 8 ký tự');
      return;
    }

    if (newPassword === currentPassword) {
      setPasswordError('Mật khẩu mới không được trùng với mật khẩu hiện tại');
      return;
    }

    if (newPassword !== confirmPassword) {
      setPasswordError('Xác nhận mật khẩu mới không khớp');
      return;
    }

    try {
      setPasswordSaving(true);
      await changePassword(currentPassword, newPassword);
      setPasswordSuccess('Đổi mật khẩu thành công! Tài khoản của bạn đã được bảo vệ.');
      setPasswordData({
        currentPassword: '',
        newPassword: '',
        confirmPassword: '',
      });
      setTimeout(() => setPasswordSuccess(null), 5000);
    } catch (err) {
      setPasswordError(err.message || 'Không thể đổi mật khẩu');
    } finally {
      setPasswordSaving(false);
    }
  }

  return (
    <div>
      <div className="page-header">
        <div>
          <h1 className="page-title">Cài đặt tài khoản</h1>
          <p className="page-subtitle">
            Quản lý thông tin quản trị viên và bảo mật đăng nhập hệ thống.
          </p>
        </div>
      </div>

      {mustChangePassword && (
        <div className="alert alert-warning" style={{ marginBottom: '24px' }}>
          <AlertTriangle size={20} color="#d97706" />
          <div>
            <strong>Yêu cầu bảo mật cấp bách:</strong> Bạn đang đăng nhập bằng mật khẩu tạm thời do hệ
            thống khởi tạo. Vui lòng đổi mật khẩu mới bên dưới để mở khóa toàn bộ quyền thao tác.
          </div>
        </div>
      )}

      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '24px' }}>
        {/* Profile Card */}
        <div className="card">
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: '10px',
              borderBottom: '1px solid var(--border)',
              paddingBottom: '12px',
              marginBottom: '16px',
            }}
          >
            <User size={20} color="var(--primary)" />
            <h3 style={{ margin: 0, fontSize: '1.05rem', fontWeight: 600 }}>Thông tin quản trị</h3>
          </div>

          {profileSuccess && (
            <div className="alert alert-success" style={{ marginBottom: '16px' }}>
              <CheckCircle size={16} />
              <span>{profileSuccess}</span>
            </div>
          )}

          {profileError && (
            <div className="alert alert-danger" style={{ marginBottom: '16px' }}>
              <AlertCircle size={16} />
              <span>{profileError}</span>
            </div>
          )}

          <form onSubmit={handleProfileSubmit}>
            <div className="form-group">
              <label className="form-label">Email tài khoản</label>
              <input
                type="text"
                disabled
                value={user?.email || ''}
                className="form-control"
                style={{ backgroundColor: 'var(--bg-main)', cursor: 'not-allowed' }}
              />
              <span style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                Email đăng nhập là duy nhất và không thể thay đổi.
              </span>
            </div>

            <div className="form-group">
              <label className="form-label">Vai trò hệ thống</label>
              <div>
                <span className="badge badge-info" style={{ textTransform: 'uppercase' }}>
                  {user?.role || 'admin'}
                </span>
              </div>
            </div>

            <div className="form-group">
              <label className="form-label">Tên hiển thị</label>
              <input
                type="text"
                required
                value={displayName}
                onChange={(e) => setDisplayName(e.target.value)}
                className="form-control"
              />
            </div>

            <button
              type="submit"
              className="btn btn-primary"
              disabled={profileSaving}
              style={{ marginTop: '12px' }}
            >
              <Save size={16} />
              <span>{profileSaving ? 'Đang lưu...' : 'Lưu thông tin'}</span>
            </button>
          </form>
        </div>

        {/* Change Password Card */}
        <div className="card">
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: '10px',
              borderBottom: '1px solid var(--border)',
              paddingBottom: '12px',
              marginBottom: '16px',
            }}
          >
            <KeyRound size={20} color="var(--primary)" />
            <h3 style={{ margin: 0, fontSize: '1.05rem', fontWeight: 600 }}>Đổi mật khẩu</h3>
          </div>

          {passwordSuccess && (
            <div className="alert alert-success" style={{ marginBottom: '16px' }}>
              <CheckCircle size={16} />
              <span>{passwordSuccess}</span>
            </div>
          )}

          {passwordError && (
            <div className="alert alert-danger" style={{ marginBottom: '16px' }}>
              <AlertCircle size={16} />
              <span>{passwordError}</span>
            </div>
          )}

          <form onSubmit={handlePasswordSubmit}>
            <div className="form-group">
              <label className="form-label">Mật khẩu hiện tại</label>
              <input
                type="password"
                required
                placeholder="Nhập mật khẩu hiện tại hoặc mật khẩu tạm"
                value={passwordData.currentPassword}
                onChange={(e) =>
                  setPasswordData({ ...passwordData, currentPassword: e.target.value })
                }
                className="form-control"
              />
            </div>

            <div className="form-group">
              <label className="form-label">Mật khẩu mới (Tối thiểu 8 ký tự)</label>
              <input
                type="password"
                required
                placeholder="Nhập mật khẩu mới an toàn"
                value={passwordData.newPassword}
                onChange={(e) =>
                  setPasswordData({ ...passwordData, newPassword: e.target.value })
                }
                className="form-control"
              />
            </div>

            <div className="form-group">
              <label className="form-label">Xác nhận mật khẩu mới</label>
              <input
                type="password"
                required
                placeholder="Nhập lại mật khẩu mới"
                value={passwordData.confirmPassword}
                onChange={(e) =>
                  setPasswordData({ ...passwordData, confirmPassword: e.target.value })
                }
                className="form-control"
              />
            </div>

            <button
              type="submit"
              className="btn btn-primary"
              disabled={passwordSaving}
              style={{ marginTop: '12px' }}
            >
              <Shield size={16} />
              <span>{passwordSaving ? 'Đang cập nhật...' : 'Cập nhật mật khẩu'}</span>
            </button>
          </form>
        </div>
      </div>
    </div>
  );
}
