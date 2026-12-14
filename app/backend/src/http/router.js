/**
 * Tiny route table. Paths can carry :params, for example /api/tenant/flats/:number
 */
export function createRouter() {
  const routes = [];

  const add = (method, path, handler) => {
    routes.push({
      method,
      parts: path.split('/').filter(Boolean),
      handler,
    });
    return api;
  };

  const api = {
    get: (path, handler) => add('GET', path, handler),
    post: (path, handler) => add('POST', path, handler),
    put: (path, handler) => add('PUT', path, handler),
    delete: (path, handler) => add('DELETE', path, handler),

    match(method, pathname) {
      const parts = pathname.split('/').filter(Boolean);
      for (const route of routes) {
        if (route.method !== method) continue;
        if (route.parts.length !== parts.length) continue;

        const params = {};
        let matched = true;
        for (let i = 0; i < route.parts.length; i += 1) {
          const expected = route.parts[i];
          if (expected.startsWith(':')) {
            params[expected.slice(1)] = decodeURIComponent(parts[i]);
          } else if (expected !== parts[i]) {
            matched = false;
            break;
          }
        }
        if (matched) return { handler: route.handler, params };
      }
      return null;
    },
  };

  return api;
}
