const errorHandler = (err, req, res, next) => {
  console.error(`[Error] ${req.method} ${req.url}:`, err);

  const statusCode = err.statusCode || 500;
  const isProduction = process.env.NODE_ENV === 'production';

  // SEC-07: In production, never expose internal error messages or stack traces
  // to clients. Only return generic messages for 500-level errors.
  let clientMessage;
  let clientDetails = null;
  if (statusCode >= 500) {
    clientMessage = isProduction
      ? 'Internal Server Error'
      : (err.message || 'Internal Server Error');
    clientDetails = isProduction ? null : (err.details || null);
  } else {
    // 4xx errors are client-caused; safe to return the message
    clientMessage = err.message || 'Bad Request';
    clientDetails = err.details || null;
  }

  res.status(statusCode).json({
    success: false,
    error: {
      code: err.code || (statusCode === 500 ? 'INTERNAL_SERVER_ERROR' : 'BAD_REQUEST'),
      message: clientMessage,
      details: clientDetails
    }
  });
};

const notFoundHandler = (req, res) => {
  res.status(404).json({
    success: false,
    error: {
      code: 'NOT_FOUND',
      message: `Resource not found: ${req.method} ${req.url}`
    }
  });
};

module.exports = {
  errorHandler,
  notFoundHandler
};
