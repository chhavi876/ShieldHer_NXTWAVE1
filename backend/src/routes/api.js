const express = require('express');
const router = express.Router();
const analysisController = require('../controllers/analysisController');

// POST /analyze
router.post('/analyze', analysisController.analyzeText);

// GET /logs (high-risk incidents only)
router.get('/logs', analysisController.getLogs);

module.exports = router;
