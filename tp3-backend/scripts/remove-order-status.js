require('dotenv').config();

const mongoose = require('mongoose');
const Order = require('../src/models/Order');

async function main() {
  const mongoUri =
    process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/pharmacy';
  await mongoose.connect(mongoUri);
  try {
    const result = await Order.collection.updateMany(
      { status: { $exists: true } },
      { $unset: { status: '' } },
    );
    console.log(`Removed status from ${result.modifiedCount} order(s).`);
  } finally {
    await mongoose.disconnect();
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
