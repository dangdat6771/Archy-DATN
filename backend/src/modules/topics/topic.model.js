const mongoose = require('mongoose');

const topicSchema = new mongoose.Schema(
  {
    title: {
      type: String,
      required: [true, 'Tên chủ đề là bắt buộc'],
      trim: true,
      minlength: [1, 'Tên chủ đề phải có ít nhất 1 ký tự'],
      maxlength: [120, 'Tên chủ đề không được vượt quá 120 ký tự'],
    },
    slug: {
      type: String,
      required: [true, 'Slug là bắt buộc'],
      unique: true,
      lowercase: true,
      trim: true,
    },
    description: {
      type: String,
      trim: true,
      default: '',
    },
    level: {
      type: Number,
      required: [true, 'Level là bắt buộc'],
      min: [1, 'Level tối thiểu là 1'],
      max: [3, 'Level tối đa là 3'],
      default: 1,
    },
    order: {
      type: Number,
      default: 0,
    },
    status: {
      type: String,
      enum: {
        values: ['draft', 'published', 'hidden'],
        message: 'Trạng thái phải là draft, published hoặc hidden',
      },
      default: 'draft',
      required: true,
    },
    isDemo: {
      type: Boolean,
      default: false,
    },
    publishedAt: {
      type: Date,
      default: null,
    },
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
    updatedBy: {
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
        return ret;
      },
    },
  }
);

// Indexes (slug is already unique via field declaration)
topicSchema.index({ status: 1, order: 1 });

const Topic = mongoose.model('Topic', topicSchema);

module.exports = Topic;
