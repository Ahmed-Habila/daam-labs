const assert = require('node:assert/strict');
const test = require('node:test');
const bcrypt = require('bcryptjs');
const request = require('supertest');
const { createApp } = require('../src/app');

const JWT_SECRET = 'test-secret-that-is-long-enough';
const objectId = (number) => String(number).padStart(24, '0');

function createTestApi() {
  const users = [];
  const products = [
    {
      _id: objectId(1),
      name: 'Paracetamol',
      description: 'Pain relief tablets',
      price: 3.5,
      stock: 5,
    },
    {
      _id: objectId(2),
      name: 'Cetirizine',
      description: 'Allergy relief',
      price: 2,
      stock: 1,
    },
  ];
  const orders = [];
  const User = {
    async create(values) {
      const user = { ...values, _id: objectId(users.length + 1) };
      users.push(user);
      return user;
    },
    findOne({ email }) {
      const user = users.find((candidate) => candidate.email === email) || null;
      return { select: async () => user };
    },
    async findById(id) {
      return users.find((candidate) => candidate._id === id) || null;
    },
  };
  const Product = {
    async findOneAndUpdate(filter, update) {
      const product = products.find(
        (candidate) =>
          candidate._id === filter._id &&
          candidate.stock >= filter.stock.$gte,
      );
      if (!product) return null;
      product.stock += update.$inc.stock;
      return product;
    },
    async updateOne(filter, update) {
      const product = products.find((candidate) => candidate._id === filter._id);
      if (!product) return { matchedCount: 0 };
      product.stock += update.$inc.stock;
      return { matchedCount: 1 };
    },
  };
  const Order = {
    async create(values) {
      const order = {
        ...values,
        _id: objectId(orders.length + 1),
        status: 'pending',
      };
      orders.push(order);
      return order;
    },
    async deleteOne({ _id }) {
      const index = orders.findIndex((order) => order._id === _id);
      if (index >= 0) orders.splice(index, 1);
    },
  };
  const app = createApp({
    jwtSecret: JWT_SECRET,
    userModel: User,
    productModel: Product,
    orderModel: Order,
  });

  return {
    app,
    products,
    orders,
    async createToken(role) {
      const email = `${role}@example.com`;
      await User.create({
        name: role,
        email,
        passwordHash: await bcrypt.hash('secure-pass-123', 10),
        role,
      });
      const response = await request(app).post('/api/auth/login').send({
        email,
        password: 'secure-pass-123',
      });
      return response.body.token;
    },
  };
}

test('stores a client order and decrements product stock', async () => {
  const api = createTestApi();
  const token = await api.createToken('client');

  const response = await request(api.app)
    .post('/api/orders')
    .set('Authorization', `Bearer ${token}`)
    .send({
      items: [
        { productId: objectId(1), quantity: 2 },
        { productId: objectId(2), quantity: 1 },
      ],
    });

  assert.equal(response.status, 201);
  assert.equal(response.body.order.totalPrice, 9);
  assert.equal(response.body.order.items.length, 2);
  assert.equal(api.products[0].stock, 3);
  assert.equal(api.products[1].stock, 0);
  assert.equal(api.orders.length, 1);
});

test('rejects insufficient stock and restores earlier stock reservations', async () => {
  const api = createTestApi();
  const token = await api.createToken('client');

  const response = await request(api.app)
    .post('/api/orders')
    .set('Authorization', `Bearer ${token}`)
    .send({
      items: [
        { productId: objectId(1), quantity: 2 },
        { productId: objectId(2), quantity: 2 },
      ],
    });

  assert.equal(response.status, 409);
  assert.equal(api.products[0].stock, 5);
  assert.equal(api.products[1].stock, 1);
  assert.equal(api.orders.length, 0);
});

test('does not allow pharmacists to place client orders', async () => {
  const api = createTestApi();
  const token = await api.createToken('pharmacist');

  const response = await request(api.app)
    .post('/api/orders')
    .set('Authorization', `Bearer ${token}`)
    .send({ items: [{ productId: objectId(1), quantity: 1 }] });

  assert.equal(response.status, 403);
  assert.equal(api.orders.length, 0);
});
