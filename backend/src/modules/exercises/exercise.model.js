const mongoose = require('mongoose');

const questionSchema = new mongoose.Schema(
  {
    qid: {
      type: String,
      required: true,
    },
    prompt: {
      type: String,
      required: true,
      trim: true,
    },
    options: {
      type: [String],
      default: [],
    },
    correctAnswers: {
      type: [String],
      required: true,
      default: [],
    },
    acceptedVariants: {
      type: [String],
      default: [],
    },
    explanation: {
      type: String,
      default: '',
    },
  },
  { _id: false }
);

const speakingSchema = new mongoose.Schema(
  {
    targetText: {
      type: String,
      default: '',
      trim: true,
    },
    maxSeconds: {
      type: Number,
      default: 30,
      min: [5, 'Thời lượng tối thiểu 5 giây'],
      max: [60, 'Thời lượng tối đa 60 giây'],
    },
  },
  { _id: false }
);

const exerciseSchema = new mongoose.Schema(
  {
    topicId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Topic',
      required: [true, 'Topic ID là bắt buộc'],
      index: true,
    },
    title: {
      type: String,
      required: [true, 'Tiêu đề bài tập là bắt buộc'],
      trim: true,
      minlength: [1, 'Tiêu đề phải có ít nhất 1 ký tự'],
      maxlength: [150, 'Tiêu đề không được vượt quá 150 ký tự'],
    },
    instructions: {
      type: String,
      trim: true,
      default: '',
    },
    type: {
      type: String,
      enum: {
        values: ['listening_mcq', 'listening_fill_blank', 'speaking_shadowing'],
        message: 'Loại bài tập MVP chỉ gồm: listening_mcq, listening_fill_blank, speaking_shadowing',
      },
      required: [true, 'Loại bài tập là bắt buộc'],
    },
    skill: {
      type: String,
      enum: ['listening', 'speaking'],
      required: true,
    },
    level: {
      type: Number,
      min: 1,
      max: 3,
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
    audioAssetId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'AudioAsset',
      default: null,
    },
    questions: {
      type: [questionSchema],
      default: [],
    },
    speaking: {
      type: speakingSchema,
      default: () => ({}),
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

// Indexes
exerciseSchema.index({ topicId: 1, status: 1, order: 1 });
exerciseSchema.index({ status: 1, skill: 1, level: 1 });

// Automatically derive skill from type before validation
exerciseSchema.pre('validate', function (next) {
  if (this.type) {
    if (this.type.startsWith('listening_')) {
      this.skill = 'listening';
    } else if (this.type === 'speaking_shadowing') {
      this.skill = 'speaking';
    }
  }
  next();
});

/**
 * Sanitize exercise object for students:
 * ABSOLUTELY HIDE correctAnswers and acceptedVariants before submission!
 */
exerciseSchema.methods.toStudentJSON = function () {
  const json = this.toJSON();

  if (Array.isArray(json.questions)) {
    json.questions = json.questions.map((q) => {
      const sanitized = { ...q };
      delete sanitized.correctAnswers;
      delete sanitized.acceptedVariants;
      return sanitized;
    });
  }

  return json;
};

const Exercise = mongoose.model('Exercise', exerciseSchema);

module.exports = Exercise;
