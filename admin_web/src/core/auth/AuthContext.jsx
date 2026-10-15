import React, { createContext, useContext, useState, useEffect } from 'react';
import { api, setAccessToken, clearAccessToken } from '../api/client';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  // Silent session restoration on initial page load using HttpOnly refresh cookie
  useEffect(() => {
    async function restoreSession() {
      try {
        const res = await api.post('/auth/refresh');
        if (res?.data?.accessToken && res?.data?.user) {
          if (res.data.user.role === 'admin') {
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

    if (res.data.user.role !== 'admin') {
      await api.post('/auth/logout').catch(() => {});
      throw new Error('Tài khoản này không có quyền truy cập trang quản trị Admin');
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
