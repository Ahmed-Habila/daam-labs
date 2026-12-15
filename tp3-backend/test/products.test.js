const assert = require('node:assert/strict');
const test = require('node:test');
const bcrypt = require('bcryptjs');
const request = require('supertest');
const { createApp } = require('../src/app');

const JWT_SECRET = 'test-secret-that-is-long-enough';
const objectId = (number) => String(number).padStart(24, '0');

function createTestApi() {
  const users = [];
  const sessions = [];
  const products = [];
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
    find() {
      const query = {
        sort() {
          return query;
        },
        limit(maximum) {
          return Promise.resolve(
            [...products]
              .sort((first, second) => first.name.localeCompare(second.name))
              .slice(0, maximum),
          );
        },
      };
      return query;
    },
    async create(values) {
      const product = { ...values, _id: objectId(products.length + 1) };
      products.push(product);
      return product;
    },
    async findByIdAndUpdate(id, values) {
      const product = products.find((candidate) => candidate._id === id);
      if (!product) return null;
      Object.assign(product, values);
      return product;
    },
    async findByIdAndDelete(id) {
      const index = products.findIndex((candidate) => candidate._id === id);
      if (index < 0) return null;
      return products.splice(index, 1)[0];
    },
  };
  const Session = {
    async create(values) {
      const session = {
        ...values,
        _id: String(sessions.length + 100).padStart(24, '0'),
      };
      sessions.push(session);
      return session;
    },
    async findOne({ _id, user, expiresAt }) {
      return sessions.find(
        (session) =>
          session._id === _id &&
          session.user === user &&
          session.expiresAt > expiresAt.$gt,
      ) || null;
    },
    async deleteOne({ _id, user }) {
      const index = sessions.findIndex(
        (session) => session._id === _id && session.user === user,
      );
      if (index >= 0) sessions.splice(index, 1);
    },
    async deleteMany() {},
  };
  return {
    app: createApp({
      jwtSecret: JWT_SECRET,
      userModel: User,
      productModel: Product,
      sessionModel: Session,
    }),
    Product,
    async createToken(role) {
      const email = `${role}@example.com`;
      await User.create({
        name: role,
        email,
        passwordHash: await bcrypt.hash('secure-pass-123', 10),
        role,
      });
      const response = await request(this.app).post('/api/auth/login').send({
        email,
        password: 'secure-pass-123',
      });
      return response.body.token;
    },
  };
}

test('lists product details for browsing clients', async () => {
  const api = createTestApi();
  await api.Product.create({
    name: 'Paracetamol',
    description: 'Pain relief tablets',
    price: 4.5,
    stock: 25,
  });
  const response = await request(api.app).get('/api/products');

  assert.equal(response.status, 200);
  assert.deepEqual(response.body.products, [
    {
      id: objectId(1),
      name: 'Paracetamol',
      description: 'Pain relief tablets',
      price: 4.5,
      stock: 25,
    },
  ]);
});

test('limits product listings to 100 results', async () => {
  const api = createTestApi();
  for (let index = 0; index < 105; index += 1) {
    await api.Product.create({
      name: `Medicine ${String(index).padStart(3, '0')}`,
      description: '',
      price: 1,
      stock: 1,
    });
  }

  const response = await request(api.app).get('/api/products');

  assert.equal(response.status, 200);
  assert.equal(response.body.products.length, 100);
});

test('restricts product changes to pharmacists and supports CRUD', async () => {
  const api = createTestApi();
  const clientToken = await api.createToken('client');
  const pharmacistToken = await api.createToken('pharmacist');
  const productInput = {
    name: 'Paracetamol',
    description: 'Pain relief tablets',
    price: 4.5,
    stock: 25,
  };

  const forbidden = await request(api.app)
    .post('/api/products')
    .set('Authorization', `Bearer ${clientToken}`)
    .send(productInput);
  assert.equal(forbidden.status, 403);

  const created = await request(api.app)
    .post('/api/products')
    .set('Authorization', `Bearer ${pharmacistToken}`)
    .send(productInput);
  assert.equal(created.status, 201);
  assert.deepEqual(created.body.product, {
    id: objectId(1),
    ...productInput,
  });

  const list = await request(api.app).get('/api/products');
  assert.equal(list.body.products.length, 1);
  assert.equal(list.body.products[0].name, 'Paracetamol');

  const updated = await request(api.app)
    .put(`/api/products/${created.body.product.id}`)
    .set('Authorization', `Bearer ${pharmacistToken}`)
    .send({ ...productInput, stock: 8 });
  assert.equal(updated.status, 200);
  assert.equal(updated.body.product.stock, 8);

  const removed = await request(api.app)
    .delete(`/api/products/${created.body.product.id}`)
    .set('Authorization', `Bearer ${pharmacistToken}`);
  assert.equal(removed.status, 204);
  assert.deepEqual((await request(api.app).get('/api/products')).body.products, []);
});

test('validates product prices and quantities', async () => {
  const api = createTestApi();
  const token = await api.createToken('pharmacist');

  const response = await request(api.app)
    .post('/api/products')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'Invalid product',
      description: '',
      price: -1,
      stock: 1.5,
    });

  assert.equal(response.status, 400);
  assert.equal(response.body.error, 'Price must be a non-negative number.');
});
