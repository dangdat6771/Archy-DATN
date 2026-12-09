-- ==============================================================================
-- Archy English - Migration 01: Authentication & Users
-- Mô đun: Đăng nhập, Quản lý tài khoản & Phiên đăng nhập (Hybrid Token)
-- (PostgreSQL 13+ hỗ trợ sẵn native gen_random_uuid() không cần cài extension ngoài)
-- ==============================================================================

-- 1. Bảng USERS (Người dùng: admin, lecturer, student)
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    display_name VARCHAR(100) NOT NULL,
    role VARCHAR(20) NOT NULL CHECK (role IN ('admin', 'lecturer', 'student')),
    status VARCHAR(20) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'disabled')),
    token_version INT NOT NULL DEFAULT 0,
    must_change_password BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_login_at TIMESTAMPTZ
);

-- Chỉ mục tối ưu hóa tìm kiếm theo email và phân quyền
CREATE UNIQUE INDEX IF NOT EXISTS idx_users_email_lower ON users (LOWER(email));
CREATE INDEX IF NOT EXISTS idx_users_role ON users (role);
CREATE INDEX IF NOT EXISTS idx_users_status ON users (status);

-- 2. Bảng SESSIONS (Quản lý Refresh Token & Chống đánh cắp token theo Token Family)
CREATE TABLE IF NOT EXISTS sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash VARCHAR(64) NOT NULL UNIQUE,
    family_id UUID NOT NULL,
    client_type VARCHAR(20) NOT NULL DEFAULT 'web' CHECK (client_type IN ('web', 'mobile')),
    is_revoked BOOLEAN NOT NULL DEFAULT false,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Chỉ mục tra cứu token hash cực nhanh O(1) và kiểm tra token family
CREATE INDEX IF NOT EXISTS idx_sessions_user_id ON sessions (user_id);
CREATE INDEX IF NOT EXISTS idx_sessions_token_hash ON sessions (token_hash);
CREATE INDEX IF NOT EXISTS idx_sessions_family_id ON sessions (family_id);

-- ==============================================================================
-- DỮ LIỆU KHỞI TẠO (SEED DATA)
-- Mật khẩu mặc định:
-- Admin:    admin@archy.edu.vn    / Admin@12345
-- Sinh viên: minhanh.k22@arch.edu.vn / Student@12345
-- Giảng viên: tutor.le@arch.edu.vn   / Tutor@12345
-- ==============================================================================

INSERT INTO users (email, password_hash, display_name, role, status, must_change_password)
VALUES 
    (
        'admin@archy.edu.vn', 
        '$2b$10$8zH2OCdZr25CgLlOmxEwZ.ElTcn9oVWKFikRgWsrJaF4nl.wBeszK', 
        'Quản trị viên Hệ thống', 
        'admin', 
        'active', 
        false
    ),
    (
        'minhanh.k22@arch.edu.vn', 
        '$2b$10$oFdOy2/3YlokuAWgwQWaj.jXhn9aiDh2c7P1f4trOgayfDRP/ZckG', 
        'Nguyễn Minh Anh', 
        'student', 
        'active', 
        false
    ),
    (
        'tutor.le@arch.edu.vn', 
        '$2b$10$uGiytFOaYTUVLKul4yhwzuLkyzXe6HsToOmYCslAjZFqowuSHQrt6', 
        'ThS. Lê Kiến Trúc', 
        'lecturer', 
        'active', 
        false
    )
ON CONFLICT (email) DO NOTHING;
