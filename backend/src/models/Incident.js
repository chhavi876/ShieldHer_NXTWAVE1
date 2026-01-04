const mongoose = require('mongoose');

const incidentSchema = new mongoose.Schema({
  transcript: { type: String, required: true },
  threat_score: { type: Number, required: true },
  reason: { type: String, required: true },
  latitude: Number,
  longitude: Number,
  timestamp: { type: Date, default: Date.now },
});

module.exports = mongoose.model('Incident', incidentSchema);
