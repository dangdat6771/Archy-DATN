import React, { useState } from 'react';
import {
  Settings,
  Shield,
  KeyRound,
  User,
  CheckCircle2,
  AlertCircle,
  AlertTriangle,
  Save,
  Lock,
  Eye,
  EyeOff,
  UserCheck,
  ShieldCheck,
  Mail,
  RefreshCw,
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
  const [showPasswords, setShowPasswords] = useState({
    current: false,
    new: false,
    confirm: false,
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
      setProfileSuccess('Cập nhật thông tin cá nhân thành công!');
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
    setPasswordError(null);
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

      setPasswordSuccess('Đổi mật khẩu thành công! Tài khoản của bạn đã được bảo vệ an toàn.');
      setPasswordData({ currentPassword: '', newPassword: '', confirmPassword: '' });
      setTimeout(() => setPasswordSuccess(null), 5000);
    } catch (err) {
      setPasswordError(err.message || 'Lỗi khi đổi mật khẩu');
    } finally {
      setPasswordSaving(false);
    }
  }

  return (
    <div>
      {/* Header trang */}
      <div className="page-header">
        <div>
          <h1 className="page-title">
            <Settings size={28} color="var(--primary)" />
            <span>Cài đặt Tài khoản Quản trị</span>
          </h1>
          <p className="page-subtitle">
            Quản lý thông tin cá nhân, cập nhật mật khẩu bảo mật và thông tin phân quyền hệ thống.
          </p>
        </div>
      </div>

      {mustChangePassword && (
        <div className="alert alert-warning" style={{ marginBottom: '24px' }}>
          <AlertTriangle size={20} color="var(--accent-orange)" />
          <div>
            <strong>Cảnh báo bảo mật quan trọng:</strong> Bạn đang sử dụng mật khẩu tạm thời. Hãy cập nhật mật khẩu mới ngay bên dưới để bảo vệ hệ thống.
          </div>
        </div>
      )}

      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(420px, 1fr))', gap: '24px' }}>
        {/* CARD 1: THÔNG TIN CÁ NHÂN */}
        <div className="card" style={{ padding: '28px', borderRadius: 'var(--radius-xl)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '12px', marginBottom: '20px' }}>
            <div
              style={{
                width: '44px',
                height: '44px',
                borderRadius: '12px',
                background: 'var(--primary-light)',
                color: 'var(--primary)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              <User size={22} />
            </div>
            <div>
              <h3 style={{ fontSize: '1.15rem', fontWeight: 800, color: 'var(--text-main)' }}>
                Hồ sơ Quản trị viên
              </h3>
              <p style={{ fontSize: '0.825rem', color: 'var(--text-muted)' }}>
                Thông tin định danh hiển thị trên hệ thống
              </p>
            </div>
          </div>

          {profileSuccess && (
            <div className="alert alert-success">
              <CheckCircle2 size={18} />
              <span>{profileSuccess}</span>
            </div>
          )}

          {profileError && (
            <div className="alert alert-error">
              <AlertCircle size={18} />
              <span>{profileError}</span>
            </div>
          )}

          <form onSubmit={handleProfileSubmit}>
            <div className="form-group">
              <label className="form-label">Email tài khoản (không thể thay đổi)</label>
              <div className="input-with-icon">
                <Mail size={18} className="field-icon" />
                <input
                  type="email"
                  value={user?.email || ''}
                  className="form-control"
                  disabled
                  style={{ backgroundColor: 'var(--bg-subtle)', color: 'var(--text-muted)' }}
                />
              </div>
            </div>

            <div className="form-group">
              <label className="form-label form-label-required">Tên hiển thị</label>
              <div className="input-with-icon">
                <User size={18} className="field-icon" />
                <input
                  type="text"
                  value={displayName}
                  onChange={(e) => setDisplayName(e.target.value)}
                  className="form-control"
                  required
                />
              </div>
            </div>

            <div className="form-group">
              <label className="form-label">Vai trò trong hệ thống</label>
              <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                <span className="badge badge-primary">Quản trị viên cấp cao (Admin)</span>
                <span className="badge badge-published">Trạng thái: Hoạt động</span>
              </div>
            </div>

            <button
              type="submit"
              className="btn btn-primary"
              disabled={profileSaving}
              style={{ marginTop: '10px' }}
            >
              {profileSaving ? (
                <>
                  <RefreshCw size={16} className="spin" />
                  <span>Đang lưu...</span>
                </>
              ) : (
                <>
                  <Save size={16} />
                  <span>Lưu thông tin hồ sơ</span>
                </>
              )}
            </button>
          </form>
        </div>

        {/* CARD 2: ĐỔI MẬT KHẨU */}
        <div className="card" style={{ padding: '28px', borderRadius: 'var(--radius-xl)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '12px', marginBottom: '20px' }}>
            <div
              style={{
                width: '44px',
                height: '44px',
                borderRadius: '12px',
                background: 'var(--accent-amber-light)',
                color: 'var(--accent-orange)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
              }}
            >
              <KeyRound size={22} />
            </div>
            <div>
              <h3 style={{ fontSize: '1.15rem', fontWeight: 800, color: 'var(--text-main)' }}>
                Đổi Mật khẩu
              </h3>
              <p style={{ fontSize: '0.825rem', color: 'var(--text-muted)' }}>
                Yêu cầu tối thiểu 8 ký tự an toàn
              </p>
            </div>
          </div>

          {passwordSuccess && (
            <div className="alert alert-success">
              <CheckCircle2 size={18} />
              <span>{passwordSuccess}</span>
            </div>
          )}

          {passwordError && (
            <div className="alert alert-error">
              <AlertCircle size={18} />
              <span>{passwordError}</span>
            </div>
          )}

          <form onSubmit={handlePasswordSubmit}>
            <div className="form-group">
              <label className="form-label form-label-required">Mật khẩu hiện tại</label>
              <div className="input-with-icon">
                <Lock size={18} className="field-icon" />
                <input
                  type={showPasswords.current ? 'text' : 'password'}
                  value={passwordData.currentPassword}
                  onChange={(e) => setPasswordData({ ...passwordData, currentPassword: e.target.value })}
                  className="form-control"
                  placeholder="Nhập mật khẩu đang dùng"
                  required
                  style={{ paddingRight: '42px' }}
                />
                <button
                  type="button"
                  className="toggle-pwd"
                  onClick={() => setShowPasswords({ ...showPasswords, current: !showPasswords.current })}
                >
                  {showPasswords.current ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
            </div>

            <div className="form-group">
              <label className="form-label form-label-required">Mật khẩu mới</label>
              <div className="input-with-icon">
                <Lock size={18} className="field-icon" />
                <input
                  type={showPasswords.new ? 'text' : 'password'}
                  value={passwordData.newPassword}
                  onChange={(e) => setPasswordData({ ...passwordData, newPassword: e.target.value })}
                  className="form-control"
                  placeholder="Tối thiểu 8 ký tự an toàn"
                  required
                  style={{ paddingRight: '42px' }}
                />
                <button
                  type="button"
                  className="toggle-pwd"
                  onClick={() => setShowPasswords({ ...showPasswords, new: !showPasswords.new })}
                >
                  {showPasswords.new ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
            </div>

            <div className="form-group">
              <label className="form-label form-label-required">Xác nhận mật khẩu mới</label>
              <div className="input-with-icon">
                <Lock size={18} className="field-icon" />
                <input
                  type={showPasswords.confirm ? 'text' : 'password'}
                  value={passwordData.confirmPassword}
                  onChange={(e) => setPasswordData({ ...passwordData, confirmPassword: e.target.value })}
                  className="form-control"
                  placeholder="Nhập lại mật khẩu mới"
                  required
                  style={{ paddingRight: '42px' }}
                />
                <button
                  type="button"
                  className="toggle-pwd"
                  onClick={() => setShowPasswords({ ...showPasswords, confirm: !showPasswords.confirm })}
                >
                  {showPasswords.confirm ? <EyeOff size={16} /> : <Eye size={16} />}
                </button>
              </div>
            </div>

            <button
              type="submit"
              className="btn btn-primary"
              disabled={passwordSaving}
              style={{ marginTop: '10px' }}
            >
              {passwordSaving ? (
                <>
                  <RefreshCw size={16} className="spin" />
                  <span>Đang xử lý...</span>
                </>
              ) : (
                <>
                  <KeyRound size={16} />
                  <span>Cập nhật mật khẩu mới</span>
                </>
              )}
            </button>
          </form>
        </div>
      </div>
    </div>
  );
}
