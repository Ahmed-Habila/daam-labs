const express = require('express');
const { createProductController } = require('../controllers/productController');
const { createAuthMiddleware } = require('../middleware/authMiddleware');
const { requireRole } = require('../middleware/requireRole');

function createProductRouter({ Product, User, Session, jwtSecret }) {
  const router = express.Router();
  const productController = createProductController({ Product });
  const authenticate = createAuthMiddleware({ User, Session, jwtSecret });
  const pharmacistOnly = [authenticate, requireRole('pharmacist')];

  router.get('/', productController.list);
  router.post('/', ...pharmacistOnly, productController.create);
  router.put('/:id', ...pharmacistOnly, productController.update);
  router.delete('/:id', ...pharmacistOnly, productController.remove);

  return router;
}

module.exports = { createProductRouter };
