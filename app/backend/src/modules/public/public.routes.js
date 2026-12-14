import { sendJson } from '../../http/respond.js';
import { listAll } from '../../models/flat.model.js';

/** Flat list for the registration page. No personal data goes out. */
export function registerPublicRoutes(router) {
  router.get('/api/public/flats', (req, res) => {
    sendJson(res, 200, {
      flats: listAll().map((row) => ({
        flatNumber: row.flat_number,
        flatType: row.flat_type,
        status: row.status,
      })),
    });
  });
}
