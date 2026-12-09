import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  LogIn,
  AlertCircle,
  Building2,
  Mail,
  Lock,
  Eye,
  EyeOff,
  ArrowRight,
  ShieldCheck,
} from 'lucide-react';
import { useAuth } from '../core/auth/AuthContext';

const REMEMBER_STORAGE_KEY = 'archy_admin_remembered_credentials';

function encodeCredentials(data) {
  try {
    const json = JSON.stringify(data);
    return btoa(unescape(encodeURIComponent(json)));
  } catch {
    return '';
  }
}

function decodeCredentials(raw) {
  try {
    if (!raw) return null;
    const json = decodeURIComponent(escape(atob(raw)));
    const parsed = JSON.parse(json);
    if (parsed && typeof parsed.email === 'string' && typeof parsed.password === 'string') {
      return parsed;
    }
    return null;
  } catch {
    return null;
  }
}

export default function LoginPage() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [rememberPassword, setRememberPassword] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);

  const { login } = useAuth();
  const navigate = useNavigate();

  // Tự động điền thông tin đăng nhập đã lưu (nếu người dùng đã bật Nhớ mật khẩu)
  useEffect(() => {
    const saved = decodeCredentials(localStorage.getItem(REMEMBER_STORAGE_KEY));
    if (saved) {
      setEmail(saved.email);
      setPassword(saved.password);
      setRememberPassword(true);
    }
  }, []);

  function handleToggleRemember(checked) {
    setRememberPassword(checked);
    if (!checked) {
      localStorage.removeItem(REMEMBER_STORAGE_KEY);
    }
  }

  async function handleSubmit(e) {
    e.preventDefault();
    setError(null);
    setLoading(true);

    try {
      await login(email, password);
      if (rememberPassword) {
        const encoded = encodeCredentials({ email: email.trim(), password });
        if (encoded) {
          localStorage.setItem(REMEMBER_STORAGE_KEY, encoded);
        }
      } else {
        localStorage.removeItem(REMEMBER_STORAGE_KEY);
      }
      navigate('/');
    } catch (err) {
      setError(err.message || 'Đăng nhập không thành công. Vui lòng kiểm tra lại tài khoản.');
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="login-screen">
      <div className="login-card">
        {/* Brand Logo & Header */}
        <div className="login-brand">
          <div className="login-icon-box">
            <Building2 size={32} />
          </div>
          <h1 className="login-title">Archy Portal</h1>
          <p className="login-tagline">
            Cổng quản trị hệ thống (Admin) &amp; Biên soạn học liệu (Khoa Ngoại ngữ)
          </p>
        </div>

        {/* Thông báo lỗi nếu có */}
        {error && (
          <div className="alert alert-error" style={{ marginBottom: '24px' }}>
            <AlertCircle size={18} style={{ flexShrink: 0 }} />
            <span>{error}</span>
          </div>
        )}

        {/* Form đăng nhập */}
        <form onSubmit={handleSubmit}>
          <div className="form-group">
            <label className="form-label" htmlFor="email">
              Email tài khoản (Admin / Khoa Ngoại ngữ)
            </label>
            <div className="input-with-icon">
              <Mail size={18} className="field-icon" />
              <input
                id="email"
                name="email"
                type="email"
                autoComplete="username"
                className="form-control"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="admin@archy.edu.vn hoặc faculty@archy.edu.vn"
                required
                autoFocus
              />
            </div>
          </div>

          <div className="form-group" style={{ marginBottom: '16px' }}>
            <label className="form-label" htmlFor="password">
              Mật khẩu truy cập
            </label>
            <div className="input-with-icon">
              <Lock size={18} className="field-icon" />
              <input
                id="password"
                name="password"
                type={showPassword ? 'text' : 'password'}
                autoComplete="current-password"
                className="form-control"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="••••••••••••"
                required
                style={{ paddingRight: '42px' }}
              />
              <button
                type="button"
                className="toggle-pwd"
                onClick={() => setShowPassword(!showPassword)}
                title={showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu'}
              >
                {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
              </button>
            </div>
          </div>

          {/* Tùy chọn Nhớ mật khẩu */}
          <div
            style={{
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              marginBottom: '24px',
            }}
          >
            <label
              htmlFor="remember-password"
              style={{
                display: 'inline-flex',
                alignItems: 'center',
                gap: '8px',
                cursor: 'pointer',
                userSelect: 'none',
                fontSize: '0.875rem',
                fontWeight: 600,
                color: 'var(--text-main)',
              }}
            >
              <input
                id="remember-password"
                type="checkbox"
                checked={rememberPassword}
                onChange={(e) => handleToggleRemember(e.target.checked)}
                style={{
                  width: '16px',
                  height: '16px',
                  accentColor: 'var(--primary)',
                  cursor: 'pointer',
                }}
              />
              <span>Nhớ mật khẩu</span>
            </label>

            {rememberPassword && (
              <span
                style={{
                  fontSize: '0.75rem',
                  color: 'var(--text-dim)',
                  fontWeight: 500,
                }}
              >
                Lưu trên trình duyệt này
              </span>
            )}
          </div>

          <button
            type="submit"
            className="btn btn-primary"
            style={{
              width: '100%',
              padding: '13px 20px',
              fontSize: '0.975rem',
              borderRadius: 'var(--radius-md)',
            }}
            disabled={loading}
          >
            {loading ? (
              <span>Đang xác thực bảo mật...</span>
            ) : (
              <>
                <LogIn size={18} />
                <span>Đăng nhập vào Bảng điều khiển</span>
                <ArrowRight size={16} />
              </>
            )}
          </button>
        </form>

        {/* Chân trang card */}
        <div
          style={{
            marginTop: '28px',
            paddingTop: '20px',
            borderTop: '1px solid var(--border-subtle)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            gap: '8px',
            color: 'var(--text-dim)',
            fontSize: '0.775rem',
            textAlign: 'center',
          }}
        >
          <ShieldCheck size={14} color="var(--success)" />
          <span>Hệ thống phân quyền RBAC tách biệt Admin &amp; Khoa Ngoại ngữ</span>
        </div>
      </div>
    </div>
  );
}
