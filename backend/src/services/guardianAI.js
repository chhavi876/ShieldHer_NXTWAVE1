const axios = require('axios');

/**
 * Calls Perplexity Pro API to get threat score and reason.
 * Returns { threat_score: Number, reason: String }
 */
async function analyzeGuardian(text, context) {
  const prompt = `You are Guardian AI, a personal safety threat detector. Analyze all signals together and return only JSON: {"threat_score": 0-100, "reason": string}.

Inputs:
- Transcript: "${text}"
- Motion: ${context.motion ? 'detected' : 'none'}
- Time of day: ${context.time}
- Location type: ${context.locationType}

Consider:
- Verbal distress (help, scream, leave me alone, don't touch, etc.)
- Isolated or public location
- Night vs day
- Motion indicating struggle

Return only JSON. No extra text.`;

  const headers = {
    'Content-Type': 'application/json',
    Authorization: `Bearer ${process.env.PERPLEXITY_API_KEY}`,
  };

  const body = {
    model: 'llama-3.1-sonar-small-128k-online',
    messages: [
      {
        role: 'user',
        content: prompt,
      },
    ],
    max_tokens: 150,
    temperature: 0.2,
  };

  try {
    console.log('Calling Perplexity with model:', body.model);
    const { data } = await axios.post(process.env.PERPLEXITY_API_URL, body, {
      headers,
      timeout: 2000, // 2 seconds
    });
    console.log('Perplexity raw response:', JSON.stringify(data, null, 2));
    const assistantMessage = data.choices?.[0]?.message?.content?.trim();
    if (!assistantMessage) {
      throw new Error('No assistant message in Perplexity response');
    }
    const result = JSON.parse(assistantMessage);
    return result;
  } catch (err) {
    console.error('Guardian AI error:', err.response?.data || err.message);
    // Enhanced fallback using all signals
    let score = 0;
    const reasons = [];

    // Transcript analysis
    const lowerText = text.toLowerCase();
    if (lowerText.includes('help') || lowerText.includes('help me')) {
      score += 30;
      reasons.push('Help keyword');
    }
    if (lowerText.includes('leave') || lowerText.includes('alone')) {
      score += 25;
      reasons.push('Leave/alone');
    }
    if (lowerText.includes('don\'t') || lowerText.includes('stop')) {
      score += 20;
      reasons.push('Resistance');
    }

    // Context signals
    if (context.motion) {
      score += 15;
      reasons.push('Motion detected');
    }
    if (context.time === 'night') {
      score += 10;
      reasons.push('Night time');
    }
    if (context.locationType === 'isolated') {
      score += 15;
      reasons.push('Isolated area');
    } else if (context.locationType === 'public') {
      score -= 5;
    }

    // Clamp to 0-100
    score = Math.min(100, Math.max(0, score));
    const finalReason = reasons.length ? reasons.join(', ') : 'Low risk';

    console.log('Fallback result:', { threat_score: score, reason: finalReason });
    return {
      threat_score: score,
      reason: finalReason,
    };
  }
}

module.exports = { analyzeGuardian };
