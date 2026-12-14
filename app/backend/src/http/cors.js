/**
 * Allows the Flutter app (web, emulator, phone) to call this API.
 * For production, replace "*" with your app's real origin.
 */
export function applyCors(req, res) {
  res.setHeader('access-control-allow-origin', '*');
  // x-payment-method is sent by the member app screenshot upload. Without
  // it here, the browser blocks that upload and reports "cannot reach".
  res.setHeader('access-control-allow-headers', 'content-type, authorization, x-payment-method, accept');
  res.setHeader('access-control-allow-methods', 'GET, POST, PUT, DELETE, OPTIONS');
  res.setHeader('access-control-max-age', '86400');

  if (req.method === 'OPTIONS') {
    res.writeHead(204);
    res.end();
    return true;
  }
  return false;
}
