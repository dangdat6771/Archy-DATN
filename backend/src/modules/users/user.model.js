const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const userSchema = new mongoose.Schema(
  {
    email: {
      type: String,
      required: [true, 'Email là bắt buộc'],
      unique: true,
      lowercase: true,
      trim: true,
      match: [/^\S+@\S+\.\S+$/, 'Email không hợp lệ'],
    },
    passwordHash: {
      type: String,
      required: [true, 'Mật khẩu là bắt buộc'],
      select: false, // Không trả về mặc định trong các truy vấn
    },
    displayName: {
      type: String,
      required: [true, 'Tên hiển thị là bắt buộc'],
      trim: true,
      minlength: [1, 'Tên hiển thị phải có ít nhất 1 ký tự'],
      maxlength: [80, 'Tên hiển thị không được vượt quá 80 ký tự'],
    },
    role: {
      type: String,
      enum: {
        values: ['student', 'admin'],
        message: 'Vai trò phải là student hoặc admin',
      },
      default: 'student',
      required: true,
    },
    status: {
      type: String,
      enum: {
        values: ['active', 'disabled'],
        message: 'Trạng thái phải là active hoặc disabled',
      },
      default: 'active',
      required: true,
    },
    mustChangePassword: {
      type: Boolean,
      default: false,
    },
    tokenVersion: {
      type: Number,
      default: 0,
    },
    lastLoginAt: {
      type: Date,
      default: null,
    },
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
  },
  {
    timestamps: true,
    toJSON: {
      transform(doc, ret) {
        ret.id = ret._id.toString();
        delete ret._id;
        delete ret.__v;
        delete ret.passwordHash;
        return ret;
      },
    },
  }
);

// Indexes
userSchema.index({ role: 1, status: 1 });

/**
 * Compare plain password with bcrypt hash
 * @param {string} candidatePassword
 * @returns {Promise<boolean>}
 */
userSchema.methods.comparePassword = async function (candidatePassword) {
  if (!this.passwordHash) return false;
  return bcrypt.compare(candidatePassword, this.passwordHash);
};

/**
 * Static helper to hash password
 * @param {string} password
 * @returns {Promise<string>}
 */
userSchema.statics.hashPassword = async function (password) {
  const salt = await bcrypt.genSalt(10);
  return bcrypt.hash(password, salt);
};

const User = mongoose.model('User', userSchema);

module.exports = User;
