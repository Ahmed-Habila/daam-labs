const express = require('express');
const { createOrderController } = require('../controllers/orderController');
const { createAuthMiddleware } = require('../middleware/authMiddleware');
const { requireRole } = require('../middleware/requireRole');

function createOrderRouter({ Order, Product, User, jwtSecret }) {
  const router = express.Router();
  const orderController = createOrderController({ Order, Product });

  router.post(
    '/',
    createAuthMiddleware({ User, jwtSecret }),
    requireRole('client'),
    orderController.create,
  );

  return router;
}

module.exports = { createOrderRouter };
