const twilio = require('twilio');

const client = twilio(process.env.TWILIO_SID, process.env.TWILIO_AUTH_TOKEN);

async function sendAlertSMS(toPhone, message) {
  try {
    await client.messages.create({
      body: message,
      from: process.env.TWILIO_PHONE_NUMBER,
      to: toPhone,
    });
    console.log('SMS alert sent');
  } catch (err) {
    console.error('Twilio SMS error:', err.message);
  }
}

module.exports = { sendAlertSMS };
