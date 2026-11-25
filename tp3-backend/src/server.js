require('dotenv').config();

const mongoose = require('mongoose');
const { createApp } = require('./app');

async function startServer() {
  const jwtSecret = process.env.JWT_SECRET;
  if (!jwtSecret) {
    throw new Error('Set JWT_SECRET in tp3-backend/.env before starting the server.');
  }

  const mongoUri =
    process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/pharmacy';
  await mongoose.connect(mongoUri);
  require('./models/Product');
  require('./models/Order');

  const app = createApp({ jwtSecret });
  const port = Number(process.env.PORT) || 3000;
  const server = app.listen(port, () => {
    console.log(`Pharmacy API listening on http://localhost:${port}`);
  });

  async function shutdown() {
    server.close(async () => {
      await mongoose.disconnect();
      process.exit(0);
    });
  }

  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

startServer().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
