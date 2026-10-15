const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const { config } = require('../../config');

/**
 * Hash a plain refresh token using SHA-256
 * @param {string} token
 * @returns {string}
 */
function hashToken(token) {
  if (!token) return '';
  return crypto.createHash('sha256').update(token).digest('hex');
}

/**
 * Generate a cryptographically secure random token (256-bit / 64 hex chars)
 * @returns {string}
 */
function generateRandomToken() {
  return crypto.randomBytes(32).toString('hex');
}

/**
 * Generate a secure random temporary password (min 10 chars, uppercase, lowercase, numbers)
 * @param {number} length
 * @returns {string}
 */
function generateRandomPassword(length = 10) {
  const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
  const lower = 'abcdefghijkmnopqrstuvwxyz';
  const digits = '23456789';
  const all = upper + lower + digits;

  // Guarantee at least 1 upper, 1 lower, 1 digit
  let pwd = [
    upper[crypto.randomInt(0, upper.length)],
    lower[crypto.randomInt(0, lower.length)],
    digits[crypto.randomInt(0, digits.length)],
  ];

  for (let i = 3; i < length; i++) {
    pwd.push(all[crypto.randomInt(0, all.length)]);
  }

  // Shuffle
  return pwd.sort(() => Math.random() - 0.5).join('');
}

/**
 * Sign JWT Access Token
 * @param {object} user Mongoose user document or object
 * @returns {string}
 */
function signAccessToken(user) {
  const payload = {
    sub: user._id ? user._id.toString() : user.id,
    role: user.role,
    tokenVersion: user.tokenVersion || 0,
  };

  return jwt.sign(payload, config.jwt.accessSecret, {
    expiresIn: config.jwt.accessExpiresIn,
  });
}

/**
 * Verify JWT Access Token
 * @param {string} token
 * @returns {object} Decoded payload
 */
function verifyAccessToken(token) {
  return jwt.verify(token, config.jwt.accessSecret);
}

module.exports = {
  hashToken,
  generateRandomToken,
  generateRandomPassword,
  signAccessToken,
  verifyAccessToken,
};
