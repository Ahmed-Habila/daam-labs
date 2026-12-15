const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const os = require('node:os');
const path = require('node:path');
const test = require('node:test');
const bcrypt = require('bcryptjs');
const request = require('supertest');
const { createApp } = require('../src/app');

const JWT_SECRET = 'test-secret-that-is-long-enough';

function createTestApi({
  profileImageDirectory = path.join(os.tmpdir(), 'daam-profile-test-images'),
} = {}) {
  const users = [];
  const sessions = [];
  const User = {
    async create(values) {
      if (users.some((user) => user.email === values.email)) {
        const error = new Error('Duplicate email.');
        error.code = 11000;
        throw error;
      }
      const id = String(users.length + 1).padStart(24, '0');
      const user = {
        address: '',
        latitude: null,
        longitude: null,
        profileImageUrl: null,
        ...values,
        _id: id,
        async save() {},
      };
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
    async deleteMany({ user, _id }) {
      for (let index = sessions.length - 1; index >= 0; index -= 1) {
        if (sessions[index].user === user && sessions[index]._id !== _id.$ne) {
          sessions.splice(index, 1);
        }
      }
    },
  };
  const app = createApp({
    userModel: User,
    sessionModel: Session,
    jwtSecret: JWT_SECRET,
    profileImageDirectory,
  });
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
    address: '',
    latitude: null,
    longitude: null,
    profileImageUrl: null,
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
    address: '',
    latitude: null,
    longitude: null,
    profileImageUrl: null,
  });
  assert.equal(typeof response.body.token, 'string');
});

test('updates the authenticated profile and supports password changes', async () => {
  const api = createTestApi();
  const registration = await request(api.app).post('/api/auth/register').send({
    name: 'Taylor Client',
    email: 'taylor@example.com',
    password: 'secure-pass-123',
  });
  const token = registration.body.token;
  const secondLogin = await request(api.app).post('/api/auth/login').send({
    email: 'taylor@example.com',
    password: 'secure-pass-123',
  });

  const update = await request(api.app)
    .patch('/api/auth/profile')
    .set('Authorization', `Bearer ${token}`)
    .send({
      name: 'Taylor Updated',
      password: 'new-secure-pass-456',
      address: '12 Example Street, Paris',
      latitude: 48.8566,
      longitude: 2.3522,
    });

  assert.equal(update.status, 200);
  assert.deepEqual(update.body.user, {
    id: '000000000000000000000001',
    name: 'Taylor Updated',
    role: 'client',
    address: '12 Example Street, Paris',
    latitude: 48.8566,
    longitude: 2.3522,
    profileImageUrl: null,
  });

  const profile = await request(api.app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${token}`);
  assert.deepEqual(profile.body.user, update.body.user);
  const revokedProfile = await request(api.app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${secondLogin.body.token}`);
  assert.equal(revokedProfile.status, 401);

  const login = await request(api.app).post('/api/auth/login').send({
    email: 'taylor@example.com',
    password: 'new-secure-pass-456',
  });
  assert.equal(login.status, 200);
  assert.equal(login.body.user.name, 'Taylor Updated');
});

test('logout revokes the active server-side session', async () => {
  const api = createTestApi();
  const registration = await request(api.app).post('/api/auth/register').send({
    name: 'Taylor Client',
    email: 'taylor@example.com',
    password: 'secure-pass-123',
  });
  const token = registration.body.token;

  const logout = await request(api.app)
    .post('/api/auth/logout')
    .set('Authorization', `Bearer ${token}`);
  assert.equal(logout.status, 204);

  const profile = await request(api.app)
    .get('/api/auth/me')
    .set('Authorization', `Bearer ${token}`);
  assert.equal(profile.status, 401);
});

test('validates profile fields and map coordinates', async () => {
  const api = createTestApi();
  const registration = await request(api.app).post('/api/auth/register').send({
    name: 'Taylor Client',
    email: 'taylor@example.com',
    password: 'secure-pass-123',
  });
  const token = registration.body.token;
  const update = (body) =>
    request(api.app)
      .patch('/api/auth/profile')
      .set('Authorization', `Bearer ${token}`)
      .send(body);

  assert.equal(
    (await update({ name: 'Taylor', latitude: 91, longitude: 0 })).status,
    400,
  );
  assert.equal((await update({ name: 'Taylor', latitude: null })).status, 400);
  assert.equal((await update({ name: ' ', password: 'short' })).status, 400);
});

test('uploads, serves, and replaces profile images', async (t) => {
  const temporaryDirectory = await fs.mkdtemp(
    path.join(os.tmpdir(), 'daam-profile-images-'),
  );
  t.after(() => fs.rm(temporaryDirectory, { recursive: true, force: true }));
  const profileImageDirectory = path.join(
    temporaryDirectory,
    'uploads',
    'profile-pictures',
  );
  const api = createTestApi({ profileImageDirectory });
  const registration = await request(api.app).post('/api/auth/register').send({
    name: 'Taylor Client',
    email: 'taylor@example.com',
    password: 'secure-pass-123',
  });
  const token = registration.body.token;
  const image = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);

  const firstUpload = await request(api.app)
    .put('/api/auth/profile/photo')
    .set('Authorization', `Bearer ${token}`)
    .attach('photo', image, {
      filename: 'avatar.png',
      contentType: 'image/png',
    });
  assert.equal(firstUpload.status, 200);
  const firstImagePath = firstUpload.body.user.profileImageUrl;
  assert.match(firstImagePath, /^\/uploads\/profile-pictures\/[\w-]+\.png$/);

  const servedImage = await request(api.app).get(firstImagePath);
  assert.equal(servedImage.status, 200);
  assert.deepEqual(servedImage.body, image);

  const invalidImage = await request(api.app)
    .put('/api/auth/profile/photo')
    .set('Authorization', `Bearer ${token}`)
    .attach('photo', Buffer.from('not an image'), {
      filename: 'invalid.png',
      contentType: 'image/png',
    });
  assert.equal(invalidImage.status, 415);

  const secondUpload = await request(api.app)
    .put('/api/auth/profile/photo')
    .set('Authorization', `Bearer ${token}`)
    .attach('photo', image, {
      filename: 'new-avatar.png',
      contentType: 'image/png',
    });
  assert.equal(secondUpload.status, 200);
  assert.notEqual(secondUpload.body.user.profileImageUrl, firstImagePath);
  await assert.rejects(
    fs.access(path.join(profileImageDirectory, path.basename(firstImagePath))),
  );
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
