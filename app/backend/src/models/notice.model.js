import { all, one, run } from '../db/index.js';

export const listAll = () =>
  all('SELECT * FROM notices ORDER BY is_pinned DESC, created_at DESC');

export const findById = (id) => one('SELECT * FROM notices WHERE id = ?', [id]);

export const countAll = () => one('SELECT COUNT(*) AS total FROM notices').total;

export function insertNotice({ id, title, content, isPinned = false }) {
  return run(
    'INSERT INTO notices (id, title, content, is_pinned) VALUES (?, ?, ?, ?)',
    [id, title, content, isPinned ? 1 : 0],
  );
}

export const removeNotice = (id) => run('DELETE FROM notices WHERE id = ?', [id]);
