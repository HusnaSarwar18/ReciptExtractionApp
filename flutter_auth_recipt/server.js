const express = require('express');
const cors = require('cors');

const app = express();
const PORT = 5000;

// Middleware
app.use(cors());
app.use(express.json({ limit: '50mb' }));

// Root endpoint
app.get('/', (req, res) => {
    res.json({
        message: 'Flutter Auth Receipt App Server',
        endpoints: {
            'GET /': 'This message',
            'GET /health': 'Health check',
            'POST /extract': 'Placeholder for text extraction (Python removed)'
        },
        status: 'Server is running - Python functionality removed'
    });
});

// Health check endpoint
app.get('/health', (req, res) => {
    res.json({
        status: 'ok',
        message: 'Flutter app server is running - Python functionality removed'
    });
});

// Placeholder extract endpoint (Python functionality removed)
app.post('/extract', (req, res) => {
    res.json({
        success: false,
        error: 'Text extraction functionality has been removed. This was previously handled by Python scripts.'
    });
});

// Start server
app.listen(PORT, '0.0.0.0', () => {
    console.log('🚀 Starting Flutter Auth Receipt App Server...');
    console.log(`📡 Server running on http://localhost:${PORT}`);
    console.log(`📱 Access from phone: http://192.168.1.6:${PORT}`);
    console.log('⚠️  Note: Python text extraction functionality has been removed');
});
