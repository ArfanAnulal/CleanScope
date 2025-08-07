// server.js

require('dotenv').config();
const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const multer = require('multer');
const cors = require('cors');
const { Server } = require('socket.io');
const http = require('http');
const Database = require('better-sqlite3');
const path = require('path');
const fs = require('fs');
const { v4: uuidv4 } = require('uuid');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST", "PUT", "DELETE"]
  }
});

// Security middleware
app.use(helmet());
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100 // limit each IP to 100 requests per windowMs
});
app.use('/auth', limiter);

// Database setup
const db_path = process.env.DATABASE_PATH || 'cleanscope.db';
const db = new Database(db_path);

// Initialize database tables
db.exec(`
  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    email TEXT UNIQUE NOT NULL,
    password TEXT NOT NULL,
    displayName TEXT NOT NULL,
    createdAt DATETIME DEFAULT CURRENT_TIMESTAMP,
    ecoPoints INTEGER DEFAULT 0
  );

  CREATE TABLE IF NOT EXISTS waste_reports (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    reporterId INTEGER NOT NULL,
    reporterName TEXT NOT NULL,
    imageUrl TEXT NOT NULL,
    longitude REAL NOT NULL,
    latitude REAL NOT NULL,
    status TEXT DEFAULT 'Reported',
    reportedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
    resolvedAt DATETIME,
    FOREIGN KEY (reporterId) REFERENCES users (id)
  );

  CREATE TABLE IF NOT EXISTS admins (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    email TEXT UNIQUE NOT NULL,
    password TEXT NOT NULL,
    createdAt DATETIME DEFAULT CURRENT_TIMESTAMP
  );
`);

// Create uploads directory
const uploadsDir = process.env.UPLOADS_DIR || path.join(__dirname, 'public', 'uploads');
if (!fs.existsSync(uploadsDir)) {
  fs.mkdirSync(uploadsDir, { recursive: true });
}

// Serve static files
app.use('/uploads', express.static(path.join(__dirname, 'public', 'uploads')));

// Multer configuration for file uploads
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, uploadsDir);
  },
  filename: (req, file, cb) => {
    const uniqueName = `${uuidv4()}${path.extname(file.originalname)}`;
    cb(null, uniqueName);
  }
});

const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5MB limit
  fileFilter: (req, file, cb) => {
    if (file.mimetype.startsWith('image/')) {
      cb(null, true);
    } else {
      cb(new Error('Only image files are allowed'));
    }
  }
});

// JWT secret
const JWT_SECRET = process.env.JWT_SECRET || 'cleanscope_secret_key_2025';
const ADMIN_JWT_SECRET = process.env.ADMIN_JWT_SECRET || 'cleanscope_admin_secret_2025';

// Middleware for user authentication
const authenticateUser = (req, res, next) => {
  const token = req.header('Authorization')?.replace('Bearer ', '');
  
  if (!token) {
    return res.status(401).json({ error: 'No token provided' });
  }

  try {
    const decoded = jwt.verify(token, JWT_SECRET);
    req.userId = decoded.userId;
    next();
  } catch (error) {
    res.status(401).json({ error: 'Invalid token' });
  }
};

// Middleware for admin authentication
const authenticateAdmin = (req, res, next) => {
  const token = req.header('Authorization')?.replace('Bearer ', '');
  
  if (!token) {
    return res.status(401).json({ error: 'No token provided' });
  }

  try {
    const decoded = jwt.verify(token, ADMIN_JWT_SECRET);
    req.adminId = decoded.adminId;
    next();
  } catch (error) {
    res.status(401).json({ error: 'Invalid admin token' });
  }
};

// Create default admin account
const createDefaultAdmin = () => {
  const adminExists = db.prepare('SELECT id FROM admins WHERE email = ?').get('admin@cleanscope.com');
  
  if (!adminExists) {
    const hashedPassword = bcrypt.hashSync('admin123', 10);
    db.prepare('INSERT INTO admins (email, password) VALUES (?, ?)').run('admin@cleanscope.com', hashedPassword);
    console.log('Default admin created: admin@cleanscope.com / admin123');
  }
};

createDefaultAdmin();

// Auth Routes
app.post('/auth/register', async (req, res) => {
  try {
    const { displayName, email, password } = req.body;

    if (!displayName || !email || !password) {
      return res.status(400).json({ error: 'All fields are required' });
    }

    if (password.length < 6) {
      return res.status(400).json({ error: 'Password must be at least 6 characters' });
    }

    // Check if user exists
    const existingUser = db.prepare('SELECT id FROM users WHERE email = ?').get(email);
    if (existingUser) {
      return res.status(400).json({ error: 'User already exists' });
    }

    // Hash password
    const hashedPassword = await bcrypt.hash(password, 10);

    // Create user
    const result = db.prepare('INSERT INTO users (displayName, email, password) VALUES (?, ?, ?)').run(displayName, email, hashedPassword);
    
    // Generate JWT
    const token = jwt.sign({ userId: result.lastInsertRowid }, JWT_SECRET, { expiresIn: '7d' });

    res.status(201).json({
      token,
      user: {
        id: result.lastInsertRowid,
        displayName,
        email,
        ecoPoints: 0,
        reportCount: 0 // A new user always has 0 reports
      }
    });
  } catch (error) {
    res.status(500).json({ error: 'Server error' });
  }
});

app.post('/auth/login', async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({ error: 'Email and password are required' });
    }

    // Find user
    const user = db.prepare('SELECT * FROM users WHERE email = ?').get(email);
    if (!user) {
      return res.status(400).json({ error: 'Invalid credentials' });
    }

    // Check password
    const isPasswordValid = await bcrypt.compare(password, user.password);
    if (!isPasswordValid) {
      return res.status(400).json({ error: 'Invalid credentials' });
    }
    
    // Get the report count for the user
    const reportCountResult = db.prepare('SELECT COUNT(*) as reportCount FROM waste_reports WHERE reporterId = ?').get(user.id);

    // Generate JWT
    const token = jwt.sign({ userId: user.id }, JWT_SECRET, { expiresIn: '7d' });

    res.json({
      token,
      user: {
        id: user.id,
        displayName: user.displayName,
        email: user.email,
        ecoPoints: user.ecoPoints,
        reportCount: reportCountResult.reportCount // Include the report count
      }
    });
  } catch (error) {
    res.status(500).json({ error: 'Server error' });
  }
});

// User Routes
app.get('/users/me', authenticateUser, (req, res) => {
  try {
    const user = db.prepare('SELECT id, displayName, email, ecoPoints, createdAt FROM users WHERE id = ?').get(req.userId);
    
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    // Get the report count and add it to the user object
    const reportCountResult = db.prepare('SELECT COUNT(*) as reportCount FROM waste_reports WHERE reporterId = ?').get(req.userId);
    user.reportCount = reportCountResult.reportCount;

    res.json(user);
  } catch (error) {
    res.status(500).json({ error: 'Server error' });
  }
});

app.get('/users/leaderboard', (req, res) => {
  try {
    const leaderboard = db.prepare('SELECT id, displayName, ecoPoints FROM users ORDER BY ecoPoints DESC LIMIT 50').all();
    res.json(leaderboard);
  } catch (error) {
    res.status(500).json({ error: 'Server error' });
  }
});

app.post('/users/claim-reward', authenticateUser, (req, res) => {
  try {
    const { pointsCost, rewardTitle } = req.body;
    const userId = req.userId;

    if (pointsCost === undefined || !rewardTitle) {
      return res.status(400).json({ error: 'Reward details (pointsCost, rewardTitle) are required' });
    }

    // Get current user points
    const user = db.prepare('SELECT ecoPoints FROM users WHERE id = ?').get(userId);

    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    // Check if user has enough points
    if (user.ecoPoints < pointsCost) {
      return res.status(400).json({ error: 'Insufficient points' });
    }

    // Deduct points
    db.prepare('UPDATE users SET ecoPoints = ecoPoints - ? WHERE id = ?').run(pointsCost, userId);

    // Fetch the updated user to return to the client
    const updatedUser = db.prepare('SELECT id, displayName, email, ecoPoints, createdAt FROM users WHERE id = ?').get(userId);
    
    // Get the report count and add it to the updated user object
    const reportCountResult = db.prepare('SELECT COUNT(*) as reportCount FROM waste_reports WHERE reporterId = ?').get(userId);
    updatedUser.reportCount = reportCountResult.reportCount;

    res.json(updatedUser);

  } catch (error) {
    console.error('Error claiming reward:', error);
    res.status(500).json({ error: 'Server error' });
  }
});


// Waste Reports Routes
app.post('/reports', authenticateUser, upload.single('image'), (req, res) => {
  try {
    const { longitude, latitude } = req.body;

    if (!req.file) {
      return res.status(400).json({ error: 'Image is required' });
    }

    if (!longitude || !latitude) {
      return res.status(400).json({ error: 'GPS coordinates are required' });
    }

    // Get user info
    const user = db.prepare('SELECT displayName FROM users WHERE id = ?').get(req.userId);
    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    // Create image URL
    const imageUrl = `/uploads/${req.file.filename}`;

    // Insert report
    const result = db.prepare(`
      INSERT INTO waste_reports (reporterId, reporterName, imageUrl, longitude, latitude) 
      VALUES (?, ?, ?, ?, ?)
    `).run(req.userId, user.displayName, imageUrl, parseFloat(longitude), parseFloat(latitude));

    // Update user points
    db.prepare('UPDATE users SET ecoPoints = ecoPoints + 10 WHERE id = ?').run(req.userId);

    const newReport = db.prepare('SELECT * FROM waste_reports WHERE id = ?').get(result.lastInsertRowid);

    // Emit to all connected clients
    io.emit('new_report', newReport);

    res.status(201).json(newReport);
  } catch (error) {
    console.error('Error creating report:', error);
    res.status(500).json({ error: 'Server error' });
  }
});

app.get('/reports', (req, res) => {
  try {
    const reports = db.prepare('SELECT * FROM waste_reports ORDER BY reportedAt DESC').all();
    res.json(reports);
  } catch (error) {
    res.status(500).json({ error: 'Server error' });
  }
});

// Admin Routes
app.post('/admin/login', async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({ error: 'Email and password are required' });
    }

    // Find admin
    const admin = db.prepare('SELECT * FROM admins WHERE email = ?').get(email);
    if (!admin) {
      return res.status(400).json({ error: 'Invalid credentials' });
    }

    // Check password
    const isPasswordValid = await bcrypt.compare(password, admin.password);
    if (!isPasswordValid) {
      return res.status(400).json({ error: 'Invalid credentials' });
    }

    // Generate JWT
    const token = jwt.sign({ adminId: admin.id }, ADMIN_JWT_SECRET, { expiresIn: '7d' });

    res.json({
      token,
      admin: {
        id: admin.id,
        email: admin.email
      }
    });
  } catch (error) {
    res.status(500).json({ error: 'Server error' });
  }
});

app.put('/admin/reports/:reportId', authenticateAdmin, (req, res) => {
  try {
    const { reportId } = req.params;
    const { status } = req.body;

    if (!['Reported', 'In Progress', 'Resolved'].includes(status)) {
      return res.status(400).json({ error: 'Invalid status' });
    }

    const resolvedAt = status === 'Resolved' ? new Date().toISOString() : null;

    db.prepare('UPDATE waste_reports SET status = ?, resolvedAt = ? WHERE id = ?').run(status, resolvedAt, reportId);

    const updatedReport = db.prepare('SELECT * FROM waste_reports WHERE id = ?').get(reportId);
    
    if (!updatedReport) {
      return res.status(404).json({ error: 'Report not found' });
    }

    // Emit to all connected clients
    io.emit('report_updated', updatedReport);

    res.json(updatedReport);
  } catch (error) {
    res.status(500).json({ error: 'Server error' });
  }
});

// WebSocket connection handling
io.on('connection', (socket) => {
  console.log('Client connected:', socket.id);

  socket.on('disconnect', () => {
    console.log('Client disconnected:', socket.id);
  });
});

// Health check
app.get('/health', (req, res) => {
  res.json({ status: 'OK', timestamp: new Date().toISOString() });
});

const PORT = process.env.PORT || 3000;
server.listen(PORT, () => {
  console.log(`CleanScope server running on port ${PORT}`);
  console.log(`Uploads directory: ${uploadsDir}`);
});