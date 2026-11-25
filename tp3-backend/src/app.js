const cors = require('cors');
const express = require('express');
const Order = require('./models/Order');
const Product = require('./models/Product');
const User = require('./models/User');
const { createAuthRouter } = require('./routes/authRoutes');
const { createOrderRouter } = require('./routes/orderRoutes');
const { createProductRouter } = require('./routes/productRoutes');

function createApp({
  jwtSecret,
  userModel = User,
  productModel = Product,
  orderModel = Order,
}) {
  if (!jwtSecret) throw new Error('JWT_SECRET is required.');

  const app = express();
  app.use(cors());
  app.use(express.json({ limit: '10kb' }));

  app.get('/api/health', (_req, res) => {
    res.json({ status: 'ok' });
  });
  app.use(
    '/api/auth',
    createAuthRouter({ User: userModel, jwtSecret }),
  );
  app.use(
    '/api/products',
    createProductRouter({ Product: productModel, User: userModel, jwtSecret }),
  );
  app.use(
    '/api/orders',
    createOrderRouter({
      Order: orderModel,
      Product: productModel,
      User: userModel,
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
    console.error(error);
    return res.status(500).json({ error: 'An unexpected server error occurred.' });
  });

  return app;
}

module.exports = { createApp };
