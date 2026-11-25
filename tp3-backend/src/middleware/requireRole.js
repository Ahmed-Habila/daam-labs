function requireRole(role) {
  return (req, res, next) => {
    if (!req.authUser || req.authUser.role !== role) {
      return res.status(403).json({ error: 'You do not have permission to do this.' });
    }
    return next();
  };
}

module.exports = { requireRole };
