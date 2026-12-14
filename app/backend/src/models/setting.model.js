import { one, run } from '../db/index.js';

export const getSetting = (key) => one('SELECT value FROM app_settings WHERE key = ?', [key])?.value ?? null;

export function setSetting(key, value) {
  return run(
    `INSERT INTO app_settings (key, value) VALUES (?, ?)
     ON CONFLICT(key) DO UPDATE SET value = excluded.value`,
    [key, value],
  );
}
