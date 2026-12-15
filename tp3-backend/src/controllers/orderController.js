const mongoose = require('mongoose');

class StockConflictError extends Error {}

function createOrderController({ Order, Product }) {
  return {
    history: asyncHandler(async (req, res) => {
      const orders = await Order.find({ user: req.authUser._id })
        .sort({ createdAt: -1 })
        .lean();
      return res.json({ orders: orders.map(toPublicOrder) });
    }),

    create: asyncHandler(async (req, res) => {
      const items = parseItems(req.body);
      if (items.error) {
        return res.status(400).json({ error: items.error });
      }

      const reservedProducts = [];
      let order;
      try {
        for (const item of items.data) {
          const product = await Product.findOneAndUpdate(
            {
              _id: item.productId,
              stock: mongoose.trusted({ $gte: item.quantity }),
            },
            { $inc: { stock: -item.quantity } },
            { new: true },
          );
          if (!product) throw new StockConflictError();
          reservedProducts.push({ product, quantity: item.quantity });
        }

        const orderItems = reservedProducts.map(({ product, quantity }) => ({
          product: product._id,
          productName: product.name,
          unitPrice: Number(product.price.toFixed(2)),
          quantity,
        }));
        const totalPrice = Number(
          orderItems
            .reduce((total, item) => total + item.unitPrice * item.quantity, 0)
            .toFixed(2),
        );
        order = await Order.create({
          user: req.authUser._id,
          items: orderItems,
          totalPrice,
        });

        return res.status(201).json({ order: toPublicOrder(order) });
      } catch (error) {
        const rollbackErrors = [];
        if (order) {
          try {
            await Order.deleteOne({ _id: order._id });
          } catch (rollbackError) {
            rollbackErrors.push(rollbackError);
          }
        }
        for (const reservation of reservedProducts) {
          try {
            const result = await Product.updateOne(
              { _id: reservation.product._id },
              { $inc: { stock: reservation.quantity } },
            );
            if (result.matchedCount !== 1) {
              rollbackErrors.push(new Error('A reserved product was not found.'));
            }
          } catch (rollbackError) {
            rollbackErrors.push(rollbackError);
          }
        }
        if (rollbackErrors.length > 0) {
          throw new AggregateError(
            [error, ...rollbackErrors],
            'Order creation failed and inventory rollback was incomplete.',
          );
        }
        if (error instanceof StockConflictError) {
          return res.status(409).json({
            error: 'A medicine is unavailable or has insufficient stock.',
          });
        }
        throw error;
      }
    }),
  };
}

function parseItems(body) {
  const items = body && typeof body === 'object' ? body.items : null;
  if (!Array.isArray(items) || items.length === 0 || items.length > 50) {
    return { error: 'An order must contain between 1 and 50 items.' };
  }

  const seenProductIds = new Set();
  const parsedItems = [];
  for (const item of items) {
    if (
      !item ||
      typeof item.productId !== 'string' ||
      !mongoose.isValidObjectId(item.productId) ||
      !Number.isInteger(item.quantity) ||
      item.quantity < 1
    ) {
      return { error: 'Each order item needs a valid product and quantity.' };
    }
    const productId = item.productId.toLowerCase();
    if (seenProductIds.has(productId)) {
      return { error: 'An order cannot include the same product more than once.' };
    }
    seenProductIds.add(productId);
    parsedItems.push({
      productId,
      quantity: item.quantity,
    });
  }

  return { data: parsedItems };
}

function toPublicOrder(order) {
  return {
    id: order._id.toString(),
    createdAt: order.createdAt?.toISOString() ?? null,
    items: order.items.map((item) => ({
      productId: item.product.toString(),
      productName: item.productName,
      unitPrice: item.unitPrice,
      quantity: item.quantity,
    })),
    totalPrice: order.totalPrice,
  };
}

function asyncHandler(handler) {
  return (req, res, next) => {
    Promise.resolve(handler(req, res, next)).catch(next);
  };
}

module.exports = { createOrderController };
