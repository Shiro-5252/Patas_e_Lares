const { healthStatus } = require('../lib/health');

// GET /api/health  ->  { "ok": true, "firebaseConfigured": true|false }
module.exports = (req, res) => {
  res.status(200).json(healthStatus(process.env));
};
