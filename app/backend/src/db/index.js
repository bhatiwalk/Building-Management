import fs from 'node:fs';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { config } from '../config.js';
import { migrate } from './migrate.js';

fs.mkdirSync(path.dirname(config.dbPath), { recursive: true });

export const db = new DatabaseSync(config.dbPath);
db.exec('PRAGMA journal_mode = WAL;');
db.exec('PRAGMA foreign_keys = ON;');
db.exec(fs.readFileSync(config.schemaPath, 'utf8'));
migrate(db);

/** One row, or null. */
export function one(sql, params = []) {
  return db.prepare(sql).get(...params) ?? null;
}

/** All rows. */
export function all(sql, params = []) {
  return db.prepare(sql).all(...params);
}

/** Write statement. */
export function run(sql, params = []) {
  return db.prepare(sql).run(...params);
}
