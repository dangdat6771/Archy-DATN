import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  Users,
  BookOpen,
  FileCheck2,
  CheckCircle2,
  ArrowRight,
  PlusCircle,
} from 'lucide-react';
import { api } from '../core/api/client';

export default function DashboardPage() {
  const [stats, setStats] = useState({
    totalUsers: 0,
    totalStudents: 0,
    totalTopics: 0,
    publishedTopics: 0,
    totalExercises: 0,
    publishedExercises: 0,
  });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    async function fetchStats() {
      try {
        setLoading(true);
        const [usersRes, studentsRes, topicsRes, exercisesRes] = await Promise.all([
          api.get('/admin/users?limit=1'),
          api.get('/admin/users?role=student&limit=1'),
          api.get('/admin/topics?limit=100'),
          api.get('/admin/exercises?limit=100'),
        ]);

        const topics = topicsRes?.data?.items || [];
        const exercises = exercisesRes?.data?.items || [];

        setStats({
          totalUsers: usersRes?.data?.pagination?.total || 0,
          totalStudents: studentsRes?.data?.pagination?.total || 0,
          totalTopics: topics.length,
          publishedTopics: topics.filter((t) => t.status === 'published').length,
          totalExercises: exercises.length,
          publishedExercises: exercises.filter((e) => e.status === 'published').length,
        });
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
          <h1 className="page-title">Tổng quan Hệ thống</h1>
          <p className="page-subtitle">Thống kê dữ liệu thực tế thời gian thực từ cơ sở dữ liệu MongoDB Atlas</p>
        </div>
      </div>

      {error && (
        <div className="alert alert-error">
          <span>{error}</span>
        </div>
      )}

      {/* Real Stats Grid */}
      <div className="stats-grid">
        <div className="stat-card">
          <div className="stat-icon" style={{ backgroundColor: '#eff6ff', color: '#2563eb' }}>
            <Users size={24} />
          </div>
          <div>
            <div className="stat-label">Tổng Sinh viên</div>
            <div className="stat-value">{loading ? '...' : stats.totalStudents}</div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon" style={{ backgroundColor: '#ecfdf5', color: '#10b981' }}>
            <BookOpen size={24} />
          </div>
          <div>
            <div className="stat-label">Chủ đề đã công bố</div>
            <div className="stat-value">
              {loading ? '...' : `${stats.publishedTopics} / ${stats.totalTopics}`}
            </div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon" style={{ backgroundColor: '#fffbeb', color: '#f59e0b' }}>
            <FileCheck2 size={24} />
          </div>
          <div>
            <div className="stat-label">Bài tập đã công bố</div>
            <div className="stat-value">
              {loading ? '...' : `${stats.publishedExercises} / ${stats.totalExercises}`}
            </div>
          </div>
        </div>

        <div className="stat-card">
          <div className="stat-icon" style={{ backgroundColor: '#f5f3ff', color: '#7c3aed' }}>
            <CheckCircle2 size={24} />
          </div>
          <div>
            <div className="stat-label">Tài khoản Quản trị</div>
            <div className="stat-value">{loading ? '...' : stats.totalUsers - stats.totalStudents}</div>
          </div>
        </div>
      </div>

      {/* Quick Navigation Cards */}
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))', gap: '20px' }}>
        <div className="card">
          <div className="card-header">
            <span style={{ fontWeight: 600 }}>Quản lý Sinh viên</span>
            <Link to="/users" className="btn btn-secondary btn-sm">
              <span>Xem tất cả</span>
              <ArrowRight size={14} />
            </Link>
          </div>
          <div className="card-body">
            <p style={{ color: 'var(--text-muted)', fontSize: '0.875rem', marginBottom: '16px' }}>
              Cấp tài khoản sinh viên mới kèm mật khẩu tạm dùng một lần, khóa hoặc reset mật khẩu.
            </p>
            <Link to="/users" className="btn btn-primary btn-sm">
              <PlusCircle size={15} />
              <span>Cấp tài khoản sinh viên</span>
            </Link>
          </div>
        </div>

        <div className="card">
          <div className="card-header">
            <span style={{ fontWeight: 600 }}>Quản lý Học liệu</span>
            <Link to="/topics" className="btn btn-secondary btn-sm">
              <span>Xem chủ đề</span>
              <ArrowRight size={14} />
            </Link>
          </div>
          <div className="card-body">
            <p style={{ color: 'var(--text-muted)', fontSize: '0.875rem', marginBottom: '16px' }}>
              Biên tập chủ đề, bài tập nghe MCQ, nghe điền từ và luyện nói shadowing trước khi công bố.
            </p>
            <div style={{ display: 'flex', gap: '8px' }}>
              <Link to="/topics" className="btn btn-primary btn-sm">
                <span>Quản lý Chủ đề</span>
              </Link>
              <Link to="/exercises" className="btn btn-secondary btn-sm">
                <span>Quản lý Bài tập</span>
              </Link>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
