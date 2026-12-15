const cors = require('cors');
const express = require('express');
const mongoose = require('mongoose');
const path = require('node:path');
const Order = require('./models/Order');
const Product = require('./models/Product');
const Session = require('./models/Session');
const User = require('./models/User');
const { createAuthRouter } = require('./routes/authRoutes');
const { createOrderRouter } = require('./routes/orderRoutes');
const { createProductRouter } = require('./routes/productRoutes');

mongoose.set('sanitizeFilter', true);

function createApp({
  jwtSecret,
  userModel = User,
  productModel = Product,
  orderModel = Order,
  sessionModel = Session,
  profileImageDirectory = path.resolve(__dirname, '../uploads/profile-pictures'),
}) {
  if (!jwtSecret) throw new Error('JWT_SECRET is required.');

  const app = express();
  app.use(cors());
  app.use(express.json({ limit: '10kb' }));
  app.use('/uploads', express.static(path.resolve(profileImageDirectory, '..')));

  app.get('/api/health', (_req, res) => {
    res.json({ status: 'ok' });
  });
  app.use(
    '/api/auth',
    createAuthRouter({
      User: userModel,
      Session: sessionModel,
      jwtSecret,
      profileImageDirectory,
    }),
  );
  app.use(
    '/api/products',
    createProductRouter({
      Product: productModel,
      User: userModel,
      Session: sessionModel,
      jwtSecret,
    }),
  );
  app.use(
    '/api/orders',
    createOrderRouter({
      Order: orderModel,
      Product: productModel,
      User: userModel,
      Session: sessionModel,
      jwtSecret,
    }),
  );

  app.use((error, _req, res, _next) => {
    if (error instanceof SyntaxError && 'body' in error) {
      return res.status(400).json({ error: 'Request body must contain valid JSON.' });
    }
    if (error.name === 'ValidationError') {
      return res.status(400).json({ error: error.message });
    }
    if (error.code === 'LIMIT_FILE_SIZE') {
      return res.status(413).json({ error: 'Profile images must be 5 MB or less.' });
    }
    if (error.name === 'MulterError') {
      return res.status(400).json({ error: 'Invalid profile image upload.' });
    }
    if (error.code === 'UNSUPPORTED_IMAGE_TYPE') {
      return res.status(415).json({ error: error.message });
    }
    console.error(error);
    return res.status(500).json({ error: 'An unexpected server error occurred.' });
  });

  return app;
}

module.exports = { createApp };
