const express = require('express');
const { createOrderController } = require('../controllers/orderController');
const { createAuthMiddleware } = require('../middleware/authMiddleware');
const { requireRole } = require('../middleware/requireRole');

function createOrderRouter({ Order, Product, User, Session, jwtSecret }) {
  const router = express.Router();
  const orderController = createOrderController({ Order, Product });
  const authenticate = createAuthMiddleware({ User, Session, jwtSecret });

  router.get('/', authenticate, requireRole('client'), orderController.history);
  router.post(
    '/',
    authenticate,
    requireRole('client'),
    orderController.create,
  );

  return router;
}

module.exports = { createOrderRouter };
