const assert = require('node:assert/strict');
const test = require('node:test');
const bcrypt = require('bcryptjs');
const request = require('supertest');
const { createApp } = require('../src/app');

const JWT_SECRET = 'test-secret-that-is-long-enough';

function createTestApi() {
  const users = [];
  const User = {
    async create(values) {
      if (users.some((user) => user.email === values.email)) {
        const error = new Error('Duplicate email.');
        error.code = 11000;
        throw error;
      }
      const id = String(users.length + 1).padStart(24, '0');
      const user = { ...values, _id: id };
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
  const app = createApp({ userModel: User, jwtSecret: JWT_SECRET });
  return {
    app,
    User,
  };
}

test('registers a client and returns the user identity and token', async () => {
  const api = createTestApi();

  const response = await request(api.app).post('/api/auth/register').send({
    name: 'Taylor Client',
    email: 'taylor@example.com',
    password: 'secure-pass-123',
    role: 'pharmacist',
  });

  assert.equal(response.status, 201);
  assert.deepEqual(response.body.user, {
    id: '000000000000000000000001',
    name: 'Taylor Client',
    role: 'client',
  });
  assert.equal(typeof response.body.token, 'string');
  assert.equal(response.body.token.length > 0, true);

  const profile = await request(api.app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${response.body.token}`);
  assert.equal(profile.status, 200);
  assert.deepEqual(profile.body.user, response.body.user);
});

test('logs in an existing user and reports invalid credentials', async () => {
  const api = createTestApi();

  await request(api.app).post('/api/auth/register').send({
    name: 'Taylor Client',
    email: 'taylor@example.com',
    password: 'secure-pass-123',
  });

  const login = await request(api.app).post('/api/auth/login').send({
    email: 'TAYLOR@example.com',
    password: 'secure-pass-123',
  });
  assert.equal(login.status, 200);
  assert.equal(login.body.user.role, 'client');

  const invalid = await request(api.app).post('/api/auth/login').send({
    email: 'taylor@example.com',
    password: 'incorrect',
  });
  assert.equal(invalid.status, 401);
  assert.equal(invalid.body.error, 'Invalid email or password.');
});

test('returns the pharmacist role for a provisioned account', async () => {
  const api = createTestApi();
  const passwordHash = await bcrypt.hash('pharmacist-pass-123', 10);
  await api.User.create({
    name: 'Morgan Pharmacist',
    email: 'morgan@example.com',
    passwordHash,
    role: 'pharmacist',
  });

  const response = await request(api.app).post('/api/auth/login').send({
    email: 'morgan@example.com',
    password: 'pharmacist-pass-123',
  });

  assert.equal(response.status, 200);
  assert.deepEqual(response.body.user, {
    id: '000000000000000000000001',
    name: 'Morgan Pharmacist',
    role: 'pharmacist',
  });
  assert.equal(typeof response.body.token, 'string');
});

test('rejects duplicate email addresses and weak passwords', async () => {
  const api = createTestApi();
  const register = (email, password) =>
    request(api.app).post('/api/auth/register').send({
      name: 'Taylor Client',
      email,
      password,
    });

  assert.equal((await register('taylor@example.com', 'secure-pass-123')).status, 201);
  assert.equal((await register('TAYLOR@example.com', 'secure-pass-123')).status, 409);
  assert.equal((await register('other@example.com', 'short')).status, 400);
});

test('rejects missing and invalid bearer tokens', async () => {
  const api = createTestApi();

  assert.equal((await request(api.app).get('/api/auth/me')).status, 401);
  assert.equal(
    (await request(api.app).get('/api/auth/me').set('Authorization', 'Bearer invalid'))
      .status,
    401,
  );
});
