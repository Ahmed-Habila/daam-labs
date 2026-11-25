const express = require('express');
const { createAuthController } = require('../controllers/authController');
const { createAuthMiddleware } = require('../middleware/authMiddleware');

function createAuthRouter({ User, jwtSecret }) {
  const router = express.Router();
  const authController = createAuthController({ User, jwtSecret });
  const authenticate = createAuthMiddleware({ User, jwtSecret });

  router.post('/register', authController.register);
  router.post('/login', authController.login);
  router.get('/me', authenticate, authController.me);

  return router;
}

module.exports = { createAuthRouter };
