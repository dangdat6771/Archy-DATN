const mongoose = require('mongoose');

const audioAssetSchema = new mongoose.Schema(
  {
    storageType: {
      type: String,
      enum: ['local'],
      default: 'local',
      required: true,
    },
    storageKey: {
      type: String,
      required: [true, 'Storage key là bắt buộc'],
      unique: true,
    },
    originalFilename: {
      type: String,
      default: '',
    },
    mimeType: {
      type: String,
      required: true,
      default: 'audio/mpeg',
    },
    sizeBytes: {
      type: Number,
      required: true,
    },
    durationSec: {
      type: Number,
      default: 0,
    },
    status: {
      type: String,
      enum: ['active', 'removed'],
      default: 'active',
      required: true,
    },
    uploadedBy: {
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

const AudioAsset = mongoose.model('AudioAsset', audioAssetSchema);

module.exports = AudioAsset;
