const { AppError } = require('../middleware/error');

const CONTRACT = Object.freeze({
  users: ['findById', 'findByEmail', 'list', 'create', 'update'],
  sessions: ['create', 'findByTokenHash', 'revokeByFamily', 'revokeByUser', 'rotate'],
  topics: ['listAdmin', 'create', 'findById', 'findBySlug', 'update', 'setStatus', 'delete', 'listPublished', 'getPublishedById'],
  lessons: ['listAdmin', 'create', 'findById', 'update', 'setStatus', 'delete', 'countByTopic', 'listPublishedByTopic'],
  exercises: ['listAdmin', 'create', 'findById', 'findByIdWithTopic', 'findByIdentifier', 'update', 'setStatus', 'delete', 'countByTopic', 'listPublishedByTopic', 'listPublished', 'findForAi'],
  attempts: ['findBySubmission', 'create', 'listOwned', 'findOwned', 'deleteOwned', 'deleteAllOwned', 'listForProgress', 'listForRecommendation', 'deleteByExerciseId'],
  audioAssets: ['create', 'findActiveById'],
});

let adapter = null;

function setRepositoryAdapter(nextAdapter) {
  adapter = nextAdapter;
}

function getStatus() {
  return adapter ? 'connected' : 'not_configured';
}

const repositories = Object.fromEntries(
  Object.entries(CONTRACT).map(([domain, methods]) => [
    domain,
    Object.fromEntries(methods.map((method) => [method, (...args) => {
      const implementation = adapter?.[domain]?.[method];
      if (!implementation) {
        throw new AppError(
          'Cơ sở dữ liệu chưa được cấu hình. Kết nối PostgreSQL ở bước thiết lập tiếp theo.',
          503,
          'DATABASE_NOT_CONFIGURED'
        );
      }
      return implementation(...args);
    }])),
  ])
);

module.exports = {
  CONTRACT,
  repositories,
  setRepositoryAdapter,
  getStatus,
};
