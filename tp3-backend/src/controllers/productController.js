const mongoose = require('mongoose');

const MAX_PRODUCT_RESULTS = 100;

function createProductController({ Product }) {
  return {
    list: asyncHandler(async (_req, res) => {
      const products = await Product.find()
        .sort({ name: 1 })
        .limit(MAX_PRODUCT_RESULTS);
      return res.json({ products: products.map(toPublicProduct) });
    }),

    create: asyncHandler(async (req, res) => {
      const values = parseProduct(req.body);
      if (values.error) {
        return res.status(400).json({ error: values.error });
      }

      const product = await Product.create(values.data);
      return res.status(201).json({ product: toPublicProduct(product) });
    }),

    update: asyncHandler(async (req, res) => {
      if (!mongoose.isValidObjectId(req.params.id)) {
        return res.status(404).json({ error: 'Product not found.' });
      }
      const values = parseProduct(req.body);
      if (values.error) {
        return res.status(400).json({ error: values.error });
      }

      const product = await Product.findByIdAndUpdate(
        req.params.id,
        values.data,
        { new: true, runValidators: true },
      );
      if (!product) {
        return res.status(404).json({ error: 'Product not found.' });
      }
      return res.json({ product: toPublicProduct(product) });
    }),

    remove: asyncHandler(async (req, res) => {
      if (!mongoose.isValidObjectId(req.params.id)) {
        return res.status(404).json({ error: 'Product not found.' });
      }
      const product = await Product.findByIdAndDelete(req.params.id);
      if (!product) {
        return res.status(404).json({ error: 'Product not found.' });
      }
      return res.status(204).end();
    }),
  };
}

function parseProduct(body) {
  const input = body && typeof body === 'object' ? body : {};
  const name = typeof input.name === 'string' ? input.name.trim() : '';
  const description =
    input.description === undefined
      ? ''
      : typeof input.description === 'string'
        ? input.description.trim()
        : null;
  const price = input.price;
  const stock = input.stock;

  if (!name || name.length > 150) {
    return { error: 'Enter a product name of 1 to 150 characters.' };
  }
  if (description === null || description.length > 2000) {
    return { error: 'Description must be 2000 characters or fewer.' };
  }
  if (typeof price !== 'number' || !Number.isFinite(price) || price < 0) {
    return { error: 'Price must be a non-negative number.' };
  }
  if (!Number.isInteger(stock) || stock < 0) {
    return { error: 'Available quantity must be a non-negative whole number.' };
  }

  return {
    data: { name, description, price, stock },
  };
}

function toPublicProduct(product) {
  return {
    id: product._id.toString(),
    name: product.name,
    description: product.description,
    price: product.price,
    stock: product.stock,
  };
}

function asyncHandler(handler) {
  return (req, res, next) => {
    Promise.resolve(handler(req, res, next)).catch(next);
  };
}

module.exports = { createProductController };
