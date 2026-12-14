import http from 'node:http';
import { config } from './config.js';
import { buildRouter } from './routes.js';
import { serveStatic } from './http/static.js';
import { applyCors } from './http/cors.js';
import { handleError, notFound, sendJson } from './http/respond.js';
import { seedIfEmpty } from './db/seed.js';

const router = buildRouter();
const serveAdmin = serveStatic(config.adminDir, '/admin');
const serveUploads = serveStatic(config.uploadsDir, '/uploads');
const serveApp = serveStatic(config.appDir);

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, `http://${req.headers.host || 'localhost'}`);

  try {
    if (applyCors(req, res)) return;

    const route = router.match(req.method, url.pathname);
    if (route) {
      req.params = route.params;
      req.query = url.searchParams;
      await route.handler(req, res);
      return;
    }

    if (url.pathname.startsWith('/api/')) {
      throw notFound('Unknown API route');
    }

    if (serveAdmin(req, res, url.pathname)) return;
    if (serveUploads(req, res, url.pathname)) return;
    if (serveApp(req, res, url.pathname)) return;

    sendJson(res, 404, { error: 'Page not found' });
  } catch (error) {
    handleError(res, error);
  }
});

const seedResult = seedIfEmpty();

server.listen(config.port, config.host, () => {
  const displayHost = config.host === '0.0.0.0' ? '127.0.0.1' : config.host;
  console.log(`Sadguru API on http://${displayHost}:${config.port}`);
  console.log(`Member app:  http://${displayHost}:${config.port}/`);
  console.log(`Caretaker:   http://${displayHost}:${config.port}/staff.html`);
  console.log(`Admin panel: http://${displayHost}:${config.port}/admin/`);
  if (config.host === '0.0.0.0') {
    console.log('Phone app: use this computer LAN address, e.g. http://192.168.1.5:4000');
  }
  console.log(`Seed: ${seedResult.seeded ? 'demo data added' : 'data already present'}`);
});
