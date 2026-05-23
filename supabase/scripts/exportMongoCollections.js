#!/usr/bin/env node
const mongoose = require('mongoose');
const fs = require('fs').promises;
const path = require('path');

const MONGO_URI = process.env.MONGO_URI || process.env.MONGODB_URI || process.env.MONGO_URL || 'mongodb://localhost:27017/zemen';
const OUT_DIR = path.resolve(__dirname, '..', 'tmp', 'mongo-exports');

async function ensureDir(dir) {
  try {
    await fs.mkdir(dir, { recursive: true });
  } catch (e) {}
}

async function exportCollections(names) {
  await mongoose.connect(MONGO_URI, { useNewUrlParser: true, useUnifiedTopology: true });
  const db = mongoose.connection.db;

  let collections = names;
  if (!collections || collections.length === 0) {
    const cols = await db.listCollections().toArray();
    collections = cols.map(c => c.name);
  }

  await ensureDir(OUT_DIR);

  for (const name of collections) {
    try {
      const col = db.collection(name);
      const docs = await col.find({}).toArray();
      const outPath = path.join(OUT_DIR, `${name}.json`);
      await fs.writeFile(outPath, JSON.stringify(docs, null, 2), 'utf8');
      console.log(`Exported ${docs.length} documents -> ${outPath}`);
    } catch (err) {
      console.error(`Failed exporting collection ${name}:`, err.message);
    }
  }

  await mongoose.disconnect();
}

const args = process.argv.slice(2);
exportCollections(args).then(() => {
  console.log('Done');
  process.exit(0);
}).catch(err => {
  console.error(err);
  process.exit(1);
});
