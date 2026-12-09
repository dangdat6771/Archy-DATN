import React from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { AuthProvider, useAuth } from './core/auth/AuthContext';
import Layout from './components/Layout';
import LoginPage from './pages/LoginPage';
import DashboardPage from './pages/DashboardPage';
import UsersPage from './pages/UsersPage';
import TopicsPage from './pages/TopicsPage';
import LessonsPage from './pages/LessonsPage';
import PracticePage from './pages/PracticePage';
import ChallengeBankPage from './pages/ChallengeBankPage';
import SettingsPage from './pages/SettingsPage';
import ResourcesPage from './pages/ResourcesPage';
import FeedbackPage from './pages/FeedbackPage';
import AiServicesPage from './pages/AiServicesPage';
import AuditLogsPage from './pages/AuditLogsPage';
import ReviewQueuePage from './pages/ReviewQueuePage';
import SpeakingGradingPage from './pages/SpeakingGradingPage';
import { RefreshCw } from 'lucide-react';

const WEB_ROLES = ['admin', 'lecturer'];

function ProtectedRoute({ children }) {
  const { user, loading } = useAuth();

  if (loading) {
    return (
      <div
        style={{
          minHeight: '100vh',
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          justifyContent: 'center',
          gap: '12px',
          color: 'var(--text-muted)',
          backgroundColor: 'var(--bg-main)',
        }}
      >
        <RefreshCw size={32} className="spin" color="var(--primary)" />
        <p style={{ fontSize: '0.875rem', fontWeight: 500 }}>Đang xác thực phiên quản trị Archy...</p>
      </div>
    );
  }

  if (!user || !WEB_ROLES.includes(user.role)) {
    return <Navigate to="/login" replace />;
  }

  return children;
}

function RoleRoute({ allowedRoles, children }) {
  const { user } = useAuth();
  if (!user || !allowedRoles.includes(user.role)) {
    return <Navigate to="/" replace />;
  }
  return children;
}

function PublicRoute({ children }) {
  const { user, loading } = useAuth();

  if (loading) {
    return null;
  }

  if (user && WEB_ROLES.includes(user.role)) {
    return <Navigate to="/" replace />;
  }

  return children;
}

export default function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          {/* Public login route */}
          <Route
            path="/login"
            element={
              <PublicRoute>
                <LoginPage />
              </PublicRoute>
            }
          />

          {/* Protected web portal routes (Admin & Khoa Ngoại ngữ) */}
          <Route
            path="/"
            element={
              <ProtectedRoute>
                <Layout />
              </ProtectedRoute>
            }
          >
            <Route index element={<DashboardPage />} />

            {/* Khoa Ngoại ngữ (lecturer) ONLY — Academic Content & Moderation */}
            <Route
              path="topics"
              element={
                <RoleRoute allowedRoles={['lecturer']}>
                  <TopicsPage />
                </RoleRoute>
              }
            />
            <Route
              path="lessons"
              element={
                <RoleRoute allowedRoles={['lecturer']}>
                  <LessonsPage />
                </RoleRoute>
              }
            />
            <Route path="exercises" element={<Navigate to="/lessons" replace />} />
            <Route
              path="practice"
              element={
                <RoleRoute allowedRoles={['lecturer']}>
                  <PracticePage />
                </RoleRoute>
              }
            />
            <Route
              path="challenge-bank"
              element={
                <RoleRoute allowedRoles={['lecturer']}>
                  <ChallengeBankPage />
                </RoleRoute>
              }
            />
            <Route
              path="speaking-grading"
              element={
                <RoleRoute allowedRoles={['lecturer']}>
                  <SpeakingGradingPage />
                </RoleRoute>
              }
            />
            <Route
              path="review-queue"
              element={
                <RoleRoute allowedRoles={['lecturer']}>
                  <ReviewQueuePage />
                </RoleRoute>
              }
            />
            <Route
              path="resources"
              element={
                <RoleRoute allowedRoles={['lecturer']}>
                  <ResourcesPage />
                </RoleRoute>
              }
            />

            {/* Admin ONLY — Users, AI Services & Audit Logs */}
            <Route
              path="users"
              element={
                <RoleRoute allowedRoles={['admin']}>
                  <UsersPage />
                </RoleRoute>
              }
            />
            <Route
              path="ai-services"
              element={
                <RoleRoute allowedRoles={['admin']}>
                  <AiServicesPage />
                </RoleRoute>
              }
            />
            <Route
              path="audit-logs"
              element={
                <RoleRoute allowedRoles={['admin']}>
                  <AuditLogsPage />
                </RoleRoute>
              }
            />

            {/* Shared: Personal Account Settings & Student Feedback */}
            <Route path="settings" element={<SettingsPage />} />
            <Route path="feedback" element={<FeedbackPage />} />
          </Route>

          {/* Fallback route */}
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}
