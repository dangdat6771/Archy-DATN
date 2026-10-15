const userService = require('./user.service');

async function listUsers(req, res, next) {
  try {
    const { page, limit, role, status, q } = req.query;
    const result = await userService.listUsers({ page, limit, role, status, q });

    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function createStudent(req, res, next) {
  try {
    const { email, displayName } = req.body;
    const result = await userService.createStudent({
      email,
      displayName,
      createdByAdminId: req.user._id,
    });

    res.status(201).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function updateUser(req, res, next) {
  try {
    const { id } = req.params;
    const { displayName, status } = req.body;

    const result = await userService.updateUser(
      id,
      { displayName, status },
      req.user._id
    );

    res.status(200).json({
      success: true,
      data: {
        user: result,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function resetPassword(req, res, next) {
  try {
    const { id } = req.params;
    const result = await userService.resetPassword(id, req.user._id);

    res.status(200).json({
      success: true,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listUsers,
  createStudent,
  updateUser,
  resetPassword,
};
