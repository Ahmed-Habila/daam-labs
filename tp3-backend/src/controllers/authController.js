const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

function createAuthController({ User, jwtSecret }) {
  return {
    register: asyncHandler(async (req, res) => {
      const body = req.body && typeof req.body === 'object' ? req.body : {};
      const name = typeof body.name === 'string' ? body.name.trim() : '';
      const email =
        typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
      const password =
        typeof body.password === 'string' ? body.password : '';

      if (!name || name.length > 100) {
        return res.status(400).json({
          error: 'Enter a name of 1 to 100 characters.',
        });
      }
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
        return res.status(400).json({ error: 'Enter a valid email address.' });
      }
      if (password.length < 8 || password.length > 72) {
        return res.status(400).json({
          error: 'Password must be between 8 and 72 characters.',
        });
      }

      try {
        const passwordHash = await bcrypt.hash(password, 10);
        const user = await User.create({
          name,
          email,
          passwordHash,
          role: 'client',
        });
        return res.status(201).json({
          user: toPublicUser(user),
          token: createToken(user, jwtSecret),
        });
      } catch (error) {
        if (error.code === 11000) {
          return res
            .status(409)
            .json({ error: 'An account with this email already exists.' });
        }
        throw error;
      }
    }),

    login: asyncHandler(async (req, res) => {
      const body = req.body && typeof req.body === 'object' ? req.body : {};
      const email =
        typeof body.email === 'string' ? body.email.trim().toLowerCase() : '';
      const password =
        typeof body.password === 'string' ? body.password : '';

      if (!email || !password) {
        return res.status(400).json({ error: 'Email and password are required.' });
      }

      const user = await User.findOne({ email }).select('+passwordHash');
      if (!user || !(await bcrypt.compare(password, user.passwordHash))) {
        return res.status(401).json({ error: 'Invalid email or password.' });
      }

      return res.json({
        user: toPublicUser(user),
        token: createToken(user, jwtSecret),
      });
    }),

    me: (req, res) => {
      return res.json({ user: toPublicUser(req.authUser) });
    },
  };
}

function toPublicUser(user) {
  return {
    id: user._id.toString(),
    name: user.name,
    role: user.role,
  };
}

function createToken(user, jwtSecret) {
  return jwt.sign({ role: user.role }, jwtSecret, {
    subject: user._id.toString(),
    expiresIn: '8h',
  });
}

function asyncHandler(handler) {
  return (req, res, next) => {
    Promise.resolve(handler(req, res, next)).catch(next);
  };
}

module.exports = { createAuthController };
