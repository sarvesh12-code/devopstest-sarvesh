const express = require('express');
const mongoose = require('mongoose');

const PORT = process.env.PORT || 3000;
const APP_ENV = process.env.APP_ENV || 'dev';
const MONGODB_URI = process.env.MONGODB_URI; // e.g., 'mongodb://user:pass@host:27017/?tls=true&retryWrites=false'

const app = express();
app.use(express.json());

app.get('/', (req, res) => {
  res.json({ ok: true, env: APP_ENV, message: 'Hello from ECS on EC2!' });
});

app.get('/health', (req, res) => res.status(200).send('ok'));

const bookSchema = new mongoose.Schema({ title: String, author: String });
const Book = mongoose.model('Book', bookSchema);

app.post('/books', async (req, res) => {
  try {
    const book = await Book.create(req.body);
    res.status(201).json(book);
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

app.get('/books', async (_req, res) => {
  try {
    const items = await Book.find({});
    res.json(items);
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

async function start() {
  if (!MONGODB_URI) {
    console.error('MONGODB_URI is not set');
    process.exit(1);
  }
  try {
    await mongoose.connect(MONGODB_URI, {
      retryWrites: false,
      tls: true,
    });
    console.log('Connected to MongoDB');
  } catch (err) {
    console.error('MongoDB connection error:', err);
    process.exit(1);
  }

  app.listen(PORT, () => console.log(`Server running on ${PORT}`));
}

start();
