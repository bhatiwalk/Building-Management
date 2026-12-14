import fs from 'node:fs';
import path from 'node:path';

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.ico': 'image/x-icon',
  '.webmanifest': 'application/manifest+json',
};

/**
 * Serves a folder of files.
 * Pass a prefix (for example "/admin") to mount the folder below that path.
 */
export function serveStatic(rootDir, prefix = '') {
  const root = path.resolve(rootDir);

  return function tryServe(req, res, pathname) {
    if (req.method !== 'GET' && req.method !== 'HEAD') return false;

    let relative;
    if (prefix) {
      if (pathname !== prefix && !pathname.startsWith(`${prefix}/`)) return false;
      relative = pathname.slice(prefix.length) || '/';
    } else {
      relative = pathname;
    }

    relative = decodeURIComponent(relative);
    if (relative === '/' || relative === '') relative = '/index.html';

    const filePath = path.resolve(path.join(root, relative));
    if (!filePath.startsWith(root)) {
      res.writeHead(403, { 'content-type': 'text/plain' });
      res.end('Forbidden');
      return true;
    }
    if (!fs.existsSync(filePath) || !fs.statSync(filePath).isFile()) return false;

    const ext = path.extname(filePath).toLowerCase();
    res.writeHead(200, {
      'content-type': MIME[ext] || 'application/octet-stream',
      'cache-control': 'no-cache',
    });
    if (req.method === 'HEAD') {
      res.end();
      return true;
    }
    fs.createReadStream(filePath).pipe(res);
    return true;
  };
}
