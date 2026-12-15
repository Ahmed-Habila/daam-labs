require('dotenv').config();

const fs = require('node:fs');
const https = require('node:https');
const path = require('node:path');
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
  const backendDirectory = path.resolve(__dirname, '..');
  const keyPath = path.resolve(
    backendDirectory,
    process.env.TLS_KEY_PATH || 'certs/local-dev/server.key',
  );
  const certificatePath = path.resolve(
    backendDirectory,
    process.env.TLS_CERT_PATH || 'certs/local-dev/server.crt',
  );
  const hasKey = fs.existsSync(keyPath);
  const hasCertificate = fs.existsSync(certificatePath);
  const hasCustomTlsPath = Boolean(
    process.env.TLS_KEY_PATH || process.env.TLS_CERT_PATH,
  );

  if (
    hasKey !== hasCertificate ||
    (hasCustomTlsPath && (!process.env.TLS_KEY_PATH || !process.env.TLS_CERT_PATH))
  ) {
    throw new Error('Both TLS_KEY_PATH and TLS_CERT_PATH must point to files.');
  }
  if (hasCustomTlsPath && (!hasKey || !hasCertificate)) {
    throw new Error('The configured TLS certificate or key file could not be found.');
  }
  if ((!hasKey || !hasCertificate) && process.env.ALLOW_INSECURE_HTTP !== 'true') {
    throw new Error(
      'TLS certificates are required. Generate a local certificate or explicitly set ALLOW_INSECURE_HTTP=true for temporary development.',
    );
  }

  const server = hasKey && hasCertificate
    ? https.createServer({
        key: fs.readFileSync(keyPath),
        cert: fs.readFileSync(certificatePath),
      }, app)
    : app;
  const protocol = hasKey && hasCertificate ? 'https' : 'http';
  const listener = server.listen(port, '0.0.0.0', () => {
    if (protocol === 'http') {
      console.warn('WARNING: API is running without TLS.');
    }
    console.log(`Pharmacy API listening on ${protocol}://localhost:${port}`);
  });

  async function shutdown() {
    listener.close(async () => {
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
