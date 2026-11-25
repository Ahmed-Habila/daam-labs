require('dotenv').config();

const bcrypt = require('bcryptjs');
const mongoose = require('mongoose');
const User = require('../src/models/User');

async function main() {
  const name = process.env.PHARMACIST_NAME?.trim();
  const email = process.env.PHARMACIST_EMAIL?.trim().toLowerCase();
  const password = process.env.PHARMACIST_PASSWORD;
  if (!name || !email || !password) {
    throw new Error(
      'Set PHARMACIST_NAME, PHARMACIST_EMAIL, and PHARMACIST_PASSWORD.',
    );
  }
  if (password.length < 8 || password.length > 72) {
    throw new Error('Pharmacist password must be between 8 and 72 characters.');
  }

  await mongoose.connect(
    process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/pharmacy',
  );
  try {
    const passwordHash = await bcrypt.hash(password, 10);
    await User.create({ name, email, passwordHash, role: 'pharmacist' });
    console.log(`Created pharmacist account for ${email}.`);
  } finally {
    await mongoose.disconnect();
  }
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
