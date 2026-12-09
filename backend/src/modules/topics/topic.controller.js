const topicService = require('./topic.service');

// Admin handlers
async function listTopicsAdmin(req, res, next) {
  try {
    const { page, limit, status, category } = req.query;
    const result = await topicService.listTopicsAdmin({ page, limit, status, category });
    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function createTopic(req, res, next) {
  try {
    const topic = await topicService.createTopic(req.body, req.user.id);
    res.status(201).json({
      success: true,
      data: {
        topic,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getTopicById(req, res, next) {
  try {
    const topic = await topicService.getTopicById(req.params.id);
    res.status(200).json({
      success: true,
      data: {
        topic,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function updateTopic(req, res, next) {
  try {
    const topic = await topicService.updateTopic(req.params.id, req.body, req.user.id);
    res.status(200).json({
      success: true,
      data: {
        topic,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function publishTopic(req, res, next) {
  try {
    const topic = await topicService.publishTopic(req.params.id, req.user.id);
    res.status(200).json({
      success: true,
      data: {
        topic,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function hideTopic(req, res, next) {
  try {
    const topic = await topicService.hideTopic(req.params.id, req.user.id);
    res.status(200).json({
      success: true,
      data: {
        topic,
      },
    });
  } catch (error) {
    next(error);
  }
}

// Student handlers
async function listTopicsForStudent(req, res, next) {
  try {
    const topics = await topicService.listTopicsForStudent(req.user?.id || null);
    res.status(200).json({
      success: true,
      data: {
        topics,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getTopicForStudent(req, res, next) {
  try {
    const topic = await topicService.getTopicForStudent(req.params.id, req.user?.id || null);
    res.status(200).json({
      success: true,
      data: {
        topic,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function deleteTopic(req, res, next) {
  try {
    const force = req.query.force === 'true';
    const result = await topicService.deleteTopic(req.params.id, force);
    res.status(200).json({
      success: true,
      message: 'Đã xóa chủ đề thành công',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listTopicsAdmin,
  createTopic,
  getTopicById,
  updateTopic,
  publishTopic,
  hideTopic,
  deleteTopic,
  listTopicsForStudent,
  getTopicForStudent,

};
