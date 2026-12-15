const jwt = require('jsonwebtoken');
const mongoose = require('mongoose');

function createAuthMiddleware({ User, Session, jwtSecret }) {
  return asyncHandler(async (req, res, next) => {
    const [scheme, token] = (req.get('authorization') || '').split(' ');
    if (scheme !== 'Bearer' || !token) {
      return res.status(401).json({ error: 'Authentication token is required.' });
    }

    let payload;
    try {
      payload = jwt.verify(token, jwtSecret);
    } catch {
      return res
        .status(401)
        .json({ error: 'Authentication token is invalid or expired.' });
    }

    if (typeof payload === 'string' || !mongoose.isValidObjectId(payload.sub)) {
      return res
        .status(401)
        .json({ error: 'Authentication token is invalid or expired.' });
    }

    if (typeof payload.sid !== 'string' || !mongoose.isValidObjectId(payload.sid)) {
      return res
        .status(401)
        .json({ error: 'Authentication token is invalid or expired.' });
    }

    const [user, session] = await Promise.all([
      User.findById(payload.sub),
      Session.findOne({
        _id: payload.sid,
        user: payload.sub,
        expiresAt: mongoose.trusted({ $gt: new Date() }),
      }),
    ]);
    if (!user) {
      return res
        .status(401)
        .json({ error: 'The account for this token was not found.' });
    }
    if (!session) {
      return res
        .status(401)
        .json({ error: 'Authentication token is invalid or expired.' });
    }

    req.authUser = user;
    req.authSession = session;
    return next();
  });
}

function asyncHandler(handler) {
  return (req, res, next) => {
    Promise.resolve(handler(req, res, next)).catch(next);
  };
}

module.exports = { createAuthMiddleware };
