const bcrypt = require('bcryptjs');
const fs = require('node:fs/promises');
const jwt = require('jsonwebtoken');
const mongoose = require('mongoose');
const path = require('node:path');

function createAuthController({ User, Session, jwtSecret }) {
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
        const session = await createSession(Session, user);
        return res.status(201).json({
          user: toPublicUser(user),
          token: createToken(user, jwtSecret, session),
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

      const session = await createSession(Session, user);
      return res.json({
        user: toPublicUser(user),
        token: createToken(user, jwtSecret, session),
      });
    }),

    me: (req, res) => {
      return res.json({ user: toPublicUser(req.authUser) });
    },

    logout: asyncHandler(async (req, res) => {
      await Session.deleteOne({
        _id: req.authSession._id,
        user: req.authUser._id,
      });
      return res.status(204).end();
    }),

    updateProfile: asyncHandler(async (req, res) => {
      const body = req.body && typeof req.body === 'object' ? req.body : {};
      const name = typeof body.name === 'string' ? body.name.trim() : '';
      if (!name || name.length > 100) {
        return res.status(400).json({
          error: 'Enter a name of 1 to 100 characters.',
        });
      }

      let passwordHash;
      if (body.password !== undefined && body.password !== '') {
        if (
          typeof body.password !== 'string' ||
          body.password.length < 8 ||
          body.password.length > 72
        ) {
          return res.status(400).json({
            error: 'Password must be between 8 and 72 characters.',
          });
        }
        passwordHash = await bcrypt.hash(body.password, 10);
      }

      const user = req.authUser;
      user.name = name;

      if (passwordHash) user.passwordHash = passwordHash;
      if (body.address !== undefined) {
        if (typeof body.address !== 'string' || body.address.length > 500) {
          return res.status(400).json({ error: 'Enter a valid address.' });
        }
        user.address = body.address.trim();
      }

      if (body.latitude !== undefined || body.longitude !== undefined) {
        const { latitude, longitude } = body;
        const validCoordinates =
          latitude === null && longitude === null ||
          typeof latitude === 'number' &&
            Number.isFinite(latitude) &&
            latitude >= -90 &&
            latitude <= 90 &&
            typeof longitude === 'number' &&
            Number.isFinite(longitude) &&
            longitude >= -180 &&
            longitude <= 180;
        if (!validCoordinates) {
          return res.status(400).json({ error: 'Enter valid map coordinates.' });
        }
        user.latitude = latitude;
        user.longitude = longitude;
      }

      await user.save();
      if (passwordHash) {
        await Session.deleteMany({
          user: user._id,
          _id: mongoose.trusted({ $ne: req.authSession._id }),
        });
      }
      return res.json({ user: toPublicUser(user) });
    }),

    updateProfilePhoto: asyncHandler(async (req, res) => {
      if (!req.file) {
        return res.status(400).json({ error: 'Choose a profile image.' });
      }
      const imageBytes = await fs.readFile(req.file.path);
      if (!isSupportedImage(imageBytes, req.file.mimetype)) {
        await fs.unlink(req.file.path);
        return res
          .status(415)
          .json({ error: 'The uploaded file is not a valid supported image.' });
      }

      const user = req.authUser;
      const previousImageUrl = user.profileImageUrl;
      user.profileImageUrl = `/uploads/profile-pictures/${req.file.filename}`;
      try {
        await user.save();
      } catch (error) {
        await fs.unlink(req.file.path).catch((cleanupError) => {
          if (cleanupError.code !== 'ENOENT') console.error(cleanupError);
        });
        throw error;
      }

      if (previousImageUrl) {
        const previousPath = path.join(
          req.file.destination,
          path.basename(previousImageUrl),
        );
        if (previousPath !== req.file.path) {
          await fs.unlink(previousPath).catch((error) => {
            if (error.code !== 'ENOENT') console.error(error);
          });
        }
      }

      return res.json({ user: toPublicUser(user) });
    }),
  };
}

function toPublicUser(user) {
  return {
    id: user._id.toString(),
    name: user.name,
    role: user.role,
    address: user.address || '',
    latitude: user.latitude ?? null,
    longitude: user.longitude ?? null,
    profileImageUrl: user.profileImageUrl || null,
  };
}

function isSupportedImage(bytes, mimetype) {
  if (mimetype === 'image/jpeg') {
    return bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
  }
  if (mimetype === 'image/png') {
    return (
      bytes.length >= 8 &&
      bytes.subarray(0, 8).equals(
        Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
      )
    );
  }
  if (mimetype === 'image/webp') {
    return (
      bytes.length >= 12 &&
      bytes.toString('ascii', 0, 4) === 'RIFF' &&
      bytes.toString('ascii', 8, 12) === 'WEBP'
    );
  }
  return false;
}

async function createSession(Session, user) {
  const expiresAt = new Date(Date.now() + 8 * 60 * 60 * 1000);
  return Session.create({ user: user._id, expiresAt });
}

function createToken(user, jwtSecret, session) {
  return jwt.sign({ role: user.role, sid: session._id.toString() }, jwtSecret, {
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
