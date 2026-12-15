const express = require('express');
const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const multer = require('multer');
const { createAuthController } = require('../controllers/authController');
const { createAuthMiddleware } = require('../middleware/authMiddleware');

function createAuthRouter({
  User,
  Session,
  jwtSecret,
  profileImageDirectory = path.resolve(__dirname, '../../uploads/profile-pictures'),
}) {
  fs.mkdirSync(profileImageDirectory, { recursive: true });
  const allowedTypes = new Map([
    ['image/jpeg', '.jpg'],
    ['image/png', '.png'],
    ['image/webp', '.webp'],
  ]);
  const upload = multer({
    storage: multer.diskStorage({
      destination: profileImageDirectory,
      filename: (_req, file, callback) => {
        callback(null, `${crypto.randomUUID()}${allowedTypes.get(file.mimetype)}`);
      },
    }),
    limits: { fileSize: 5 * 1024 * 1024, files: 1 },
    fileFilter: (_req, file, callback) => {
      if (!allowedTypes.has(file.mimetype)) {
        const error = new Error('Only JPEG, PNG, and WebP images are allowed.');
        error.code = 'UNSUPPORTED_IMAGE_TYPE';
        callback(error);
        return;
      }
      callback(null, true);
    },
  });
  const router = express.Router();
  const authController = createAuthController({ User, Session, jwtSecret });
  const authenticate = createAuthMiddleware({ User, Session, jwtSecret });

  router.post('/register', authController.register);
  router.post('/login', authController.login);
  router.get('/me', authenticate, authController.me);
  router.post('/logout', authenticate, authController.logout);
  router.patch('/profile', authenticate, authController.updateProfile);
  router.put(
    '/profile/photo',
    authenticate,
    upload.single('photo'),
    authController.updateProfilePhoto,
  );

  return router;
}

module.exports = { createAuthRouter };
