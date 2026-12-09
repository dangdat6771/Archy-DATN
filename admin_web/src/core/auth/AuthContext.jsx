import React, { createContext, useContext, useState, useEffect } from 'react';
import { api, setAccessToken, clearAccessToken } from '../api/client';

const AuthContext = createContext(null);
const WEB_ROLES = ['admin', 'lecturer'];

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  // Silent session restoration on initial page load using HttpOnly refresh cookie
  useEffect(() => {
    async function restoreSession() {
      try {
        const res = await api.post('/auth/refresh');
        if (res?.data?.accessToken && res?.data?.user) {
          if (WEB_ROLES.includes(res.data.user.role)) {
            setAccessToken(res.data.accessToken);
            setUser(res.data.user);
          } else {
            clearAccessToken();
            setUser(null);
          }
        }
      } catch {
        // No active session
        clearAccessToken();
        setUser(null);
      } finally {
        setLoading(false);
      }
    }

    restoreSession();
  }, []);

  async function login(email, password) {
    const res = await api.post('/auth/login', {
      email,
      password,
      clientType: 'web',
    });

    if (!WEB_ROLES.includes(res.data.user.role)) {
      await api.post('/auth/logout').catch(() => {});
      throw new Error('Tài khoản này không có quyền truy cập Cổng quản trị Web');
    }

    setAccessToken(res.data.accessToken);
    setUser(res.data.user);
    return res.data.user;
  }

  async function logout() {
    try {
      await api.post('/auth/logout');
    } finally {
      clearAccessToken();
      setUser(null);
    }
  }

  async function changePassword(currentPassword, newPassword) {
    const res = await api.post('/auth/change-password', {
      currentPassword,
      newPassword,
      clientType: 'web',
    });

    if (res?.data?.accessToken) {
      setAccessToken(res.data.accessToken);
    }
    if (res?.data?.user) {
      setUser(res.data.user);
      // Nếu admin đang bật "Nhớ mật khẩu", tự động đồng bộ mật khẩu mới vào bộ nhớ trình duyệt
      try {
        const raw = localStorage.getItem('archy_admin_remembered_credentials');
        if (raw) {
          const parsed = JSON.parse(decodeURIComponent(escape(atob(raw))));
          if (parsed?.email) {
            const updated = btoa(
              unescape(encodeURIComponent(JSON.stringify({ email: parsed.email, password: newPassword })))
            );
            localStorage.setItem('archy_admin_remembered_credentials', updated);
          }
        }
      } catch {
        // Ignore storage sync error
      }
    }
    return res.data.user;
  }

  return (
    <AuthContext.Provider
      value={{
        user,
        loading,
        login,
        logout,
        changePassword,
        isAdmin: user?.role === 'admin',
        isLecturer: user?.role === 'lecturer',
        mustChangePassword: Boolean(user?.mustChangePassword),
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
}
