const express = require('express');
const router = express.Router();
const aiService = require('../services/aiService');
const rateLimit = require('express-rate-limit');
const { authenticateToken } = require('../middleware/auth');
const Logger = require('../utils/logger');

// Rate limiting for AI endpoints to prevent abuse
const aiRateLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 30, // limit each IP to 30 AI requests per windowMs
  message: {
    success: false,
    error: { code: 'RATE_LIMIT_EXCEEDED', message: 'Too many AI requests from this IP, please try again later.' }
  }
});

// Apply rate limiter to all AI routes
router.use(aiRateLimiter);

// Helper to generate or read correlation ID
function getCorrelationId(req) {
  const headerId = req.headers['x-request-id'] || req.headers['x-correlation-id'];
  if (headerId && typeof headerId === 'string' && headerId.trim().length > 0) {
    return headerId.trim();
  }
  return `AI-REQ-${Date.now()}-${Math.floor(1000 + Math.random() * 9000)}`;
}

// POST /api/v1/ai/query
// General assistant endpoint with structured diagnostics
router.post('/query', async (req, res, next) => {
  const requestId = getCorrelationId(req);
  const startTime = Date.now();

  try {
    const { prompt } = req.body;
    if (!prompt || typeof prompt !== 'string') {
      Logger.warn('[AI Query Rejected: Missing Prompt]', { requestId });
      return res.status(400).json({
        success: false,
        error: { code: 'BAD_REQUEST', message: 'Prompt string is required' }
      });
    }

    const promptSnippet = prompt.length > 80 ? `${prompt.substring(0, 80)}...` : prompt;
    Logger.info('[AI Query Received]', {
      requestId,
      promptSnippet,
      promptLength: prompt.length,
      hasOpenAiKey: !!aiService.openai
    });

    const aiResponse = await aiService.ask(prompt, requestId);
    const durationMs = Date.now() - startTime;

    Logger.info('[AI Query Response Sent]', {
      requestId,
      language: aiResponse.language,
      source: aiResponse.source || (aiResponse.isLocalKnowledge ? 'local_knowledge' : 'openai'),
      durationMs
    });

    res.json({
      ...aiResponse,
      requestId,
      durationMs
    });
  } catch (err) {
    const durationMs = Date.now() - startTime;
    Logger.error('[AI Query Failed]', {
      requestId,
      error: err.message,
      durationMs
    });
    next(err);
  }
});

// POST /api/v1/ai/plan
// Plan My Visit endpoint
router.post('/plan', async (req, res, next) => {
  try {
    const details = req.body;
    if (!details || typeof details !== 'object') {
      return res.status(400).json({
        success: false,
        error: { code: 'BAD_REQUEST', message: 'Trip details object is required' }
      });
    }

    const aiResponse = await aiService.planTrip(details);
    res.json(aiResponse);
  } catch (err) {
    next(err);
  }
});

// POST /api/v1/ai/sos
// Emergency SOS Assistant endpoint
router.post('/sos', async (req, res, next) => {
  try {
    const { prompt } = req.body;
    if (!prompt || typeof prompt !== 'string') {
      return res.status(400).json({
        success: false,
        error: { code: 'BAD_REQUEST', message: 'Prompt string is required' }
      });
    }

    const aiResponse = await aiService.answerEmergencyQuestion(prompt);
    res.json(aiResponse);
  } catch (err) {
    next(err);
  }
});

module.exports = router;
