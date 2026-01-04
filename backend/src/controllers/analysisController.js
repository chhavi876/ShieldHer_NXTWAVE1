const Incident = require('../models/Incident');
const { analyzeGuardian } = require('../services/guardianAI');
const { sendAlertSMS } = require('../services/smsService');

/** POST /analyze */
exports.analyzeText = async (req, res) => {
  try {
    const {
      transcript,
      motion,
      time,
      locationType,
      lat,
      lng,
      phone,
    } = req.body;

    if (!transcript) {
      return res.status(400).json({ error: 'transcript required' });
    }

    // Guardian AI reasoning
    const { threat_score, reason } = await analyzeGuardian(transcript, {
      motion,
      time,
      locationType,
    });

    // Shield Mode if high risk
    if (threat_score > 70) {
      // Store incident
      await Incident.create({
        transcript,
        threat_score,
        reason,
        latitude: lat,
        longitude: lng,
      });
      // Send SMS alert
      if (phone) {
        const msg = `ShieldHer Alert! Threat score: ${threat_score}. Reason: ${reason}. Location: https://maps.google.com/?q=${lat},${lng}`;
        await sendAlertSMS(phone, msg);
      }
    }

    return res.json({ threat_score, reason });
  } catch (err) {
    console.error('Analyze error:', err.message);
    return res.status(500).json({ error: 'Server error' });
  }
};

/** GET /logs */
exports.getLogs = async (req, res) => {
  try {
    const logs = await Incident.find().sort({ timestamp: -1 });
    res.json(logs);
  } catch (err) {
    console.error('Get logs error:', err.message);
    res.status(500).json({ error: 'Server error' });
  }
};
