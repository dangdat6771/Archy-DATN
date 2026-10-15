const mongoose = require('mongoose');

const attemptSchema = new mongoose.Schema(
  {
    userId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    exerciseId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Exercise',
      required: true,
      index: true,
    },
    topicId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Topic',
      required: true,
      index: true,
    },
    skill: {
      type: String,
      enum: ['listening', 'speaking'],
      required: true,
    },
    type: {
      type: String,
      enum: ['listening_mcq', 'listening_fill_blank', 'speaking_shadowing'],
      required: true,
    },
    submissionId: {
      type: String,
      required: true,
    },
    requestFingerprint: {
      type: String,
      required: true,
    },
    status: {
      type: String,
      enum: ['completed', 'partial', 'failed'],
      default: 'completed',
      required: true,
    },
    answers: [
      {
        qid: { type: String, required: true },
        value: { type: String, default: '' },
      },
    ],
    result: {
      correct: { type: Number, default: 0 },
      total: { type: Number, default: 0 },
      percent: { type: Number, default: 0 },
      // Dành riêng cho speaking ở M8
      matchedWords: { type: Number },
      totalWords: { type: Number },
    },
    itemResults: [
      {
        qid: { type: String, required: true },
        isCorrect: { type: Boolean, required: true },
        explanation: { type: String, default: '' },
        studentAnswer: { type: String, default: '' },
        correctAnswers: [{ type: String }],
      },
    ],
    speaking: {
      sttProvider: { type: String },
      sttStatus: { type: String },
      transcript: { type: String },
      similarity: {
        matchedWords: { type: Number },
        totalWords: { type: Number },
        percent: { type: Number },
        missingWords: [{ type: String }],
      },
      feedbackStatus: { type: String, enum: ['skipped', 'ok', 'failed'] },
      feedbackText: { type: String },
      durationSec: { type: Number },
    },
    exerciseUpdatedAt: {
      type: Date,
      default: Date.now,
    },
    submittedAt: {
      type: Date,
      default: Date.now,
      required: true,
    },
  },
  {
    timestamps: true,
  }
);

// Idempotency: Unique constraint on (userId, submissionId)
attemptSchema.index({ userId: 1, submissionId: 1 }, { unique: true, name: 'uniq_user_submission' });

// Query indexes for progress and history (DATABASE.md §5.6)
attemptSchema.index({ userId: 1, submittedAt: -1 }, { name: 'idx_user_submittedAt' });
attemptSchema.index({ userId: 1, topicId: 1, submittedAt: -1 }, { name: 'idx_user_topic_submittedAt' });

const Attempt = mongoose.model('Attempt', attemptSchema);

module.exports = Attempt;
