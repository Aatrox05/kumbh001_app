const fs = require('fs');
const http = require('http');
const https = require('https');
const path = require('path');
const app = require('./src/app');

const PORT = process.env.PORT || 3000;
const HTTPS_PORT = process.env.HTTPS_PORT || 3443;
const USE_HTTPS = process.env.USE_HTTPS === 'true';

let server;

if (USE_HTTPS && process.env.SSL_KEY_PATH && process.env.SSL_CERT_PATH) {
  try {
    const key = fs.readFileSync(path.resolve(process.env.SSL_KEY_PATH));
    const cert = fs.readFileSync(path.resolve(process.env.SSL_CERT_PATH));
    server = https.createServer({ key, cert }, app).listen(HTTPS_PORT, () => {
      console.log(`====================================================`);
      console.log(`🔒 Nashik Kumbh Mela Backend API Running (HTTPS)`);
      console.log(`📍 Port: ${HTTPS_PORT}`);
      console.log(`🌐 Base URL: https://localhost:${HTTPS_PORT}/api/v1`);
      console.log(`====================================================`);
    });
  } catch (err) {
    console.error(`⚠️ Failed to start HTTPS server, falling back to HTTP: ${err.message}`);
    server = app.listen(PORT, () => {
      console.log(`🚀 Nashik Kumbh Mela Backend API Running (HTTP) on port ${PORT}`);
    });
  }
} else {
  server = app.listen(PORT, () => {
    console.log(`====================================================`);
    console.log(`🚀 Nashik Kumbh Mela Backend API Server Running`);
    console.log(`📍 Port: ${PORT}`);
    console.log(`🌐 Base URL: http://localhost:${PORT}/api/v1`);
    console.log(`====================================================`);
  });
}

process.on('SIGTERM', () => {
  console.log('SIGTERM signal received. Shutting down gracefully.');
  if (server) {
    server.close(() => {
      console.log('Server closed.');
    });
  }
});
