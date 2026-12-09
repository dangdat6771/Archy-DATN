const request = require('supertest');
const app = require('../src/app');
const aiService = require('../src/modules/ai/ai.service');
const { config } = require('../src/config');

describe('AI & Speech-to-Text Module Unit & Endpoint Tests', () => {
  beforeAll(() => {
    config.ai.feedbackEnabled = true;
  });
  describe('AI Service Logic & Safety', () => {
    it('getAiStatus trả về đầy đủ thông số kết nối, quota và tính năng', async () => {
      const status = await aiService.getAiStatus();
      expect(status).toHaveProperty('gemini');
      expect(status).toHaveProperty('stt');
      expect(status).toHaveProperty('freeTierQuota');
      expect(status.freeTierQuota.rpm).toBe(15);
      expect(status.freeTierQuota.rpd).toBe(1500);
      expect(status).toHaveProperty('features');
      expect(status.features.speakingEvaluation).toBe(true);
    });

    it('evaluateSpeaking xử lý an toàn khi transcript và audio rỗng (trả về unclear)', async () => {
      const result = await aiService.evaluateSpeaking({
        referenceText: 'Hello architecture student',
        studentTranscript: '',
      });

      expect(result.status).toBe('unclear');
      expect(result.isAcceptable).toBe(false);
      expect(result.similarityScore).toBe(0);
      expect(result.contentFeedback).toContain('Không nhận diện được giọng nói');
    });

    it('lookupArchitectureTerm ném lỗi validation khi term bị rỗng', async () => {
      await expect(aiService.lookupArchitectureTerm({ term: '' })).rejects.toThrow(
        'Từ hoặc cụm từ tra cứu không được để trống'
      );
    });

    it('generateExerciseDraft ném lỗi validation khi thiếu topicTitle', async () => {
      await expect(aiService.generateExerciseDraft({ topicTitle: '' })).rejects.toThrow(
        'Tên chủ đề là bắt buộc'
      );
    });

    it('updateAiSettings cho phép bật/tắt tính năng an toàn', () => {
      const updated = aiService.updateAiSettings({
        features: { dictionaryLookup: false },
        feedbackEnabled: true,
      });

      expect(updated.features.dictionaryLookup).toBe(false);

      // Re-enable
      aiService.updateAiSettings({
        features: { dictionaryLookup: true },
        feedbackEnabled: true,
      });
    });
  });

  describe('Admin AI Endpoints Security Guards', () => {
    it('GET /api/v1/admin/ai/status từ chối truy cập 401 khi chưa xác thực', async () => {
      const res = await request(app).get('/api/v1/admin/ai/status');
      expect(res.status).toBe(401);
      expect(res.body.success).toBe(false);
    });

    it('POST /api/v1/admin/ai/generate-draft từ chối truy cập 401 khi chưa xác thực', async () => {
      const res = await request(app).post('/api/v1/admin/ai/generate-draft').send({
        topicTitle: 'Design Studio',
      });
      expect(res.status).toBe(401);
    });
  });
});
