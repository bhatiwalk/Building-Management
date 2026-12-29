/**
 * Adds the new columns and the "admin" role to an existing database.
 * Runs on every boot and does nothing when the database is already current.
 */

const USERS_DDL = `
  CREATE TABLE users (
    id                TEXT PRIMARY KEY,
    full_name         TEXT NOT NULL,
    email             TEXT NOT NULL UNIQUE,
    phone             TEXT,
    role              TEXT NOT NULL CHECK (role IN ('admin', 'owner', 'caretaker', 'tenant')),
    flat_number       TEXT,
    staff_role        TEXT,
    address           TEXT,
    aadhar_number     TEXT,
    join_date         TEXT,
    emergency_contact TEXT,
    members           TEXT,
    notes             TEXT,
    status            TEXT NOT NULL DEFAULT 'Active' CHECK (status IN ('Pending', 'Active', 'Blocked')),
    password_hash     TEXT NOT NULL,
    is_active         INTEGER NOT NULL DEFAULT 1,
    created_at        TEXT NOT NULL DEFAULT (datetime('now'))
  )`;

const USER_COLUMNS = {
  address: 'TEXT',
  aadhar_number: 'TEXT',
  join_date: 'TEXT',
  emergency_contact: 'TEXT',
  members: 'TEXT',
  notes: 'TEXT',
  status: "TEXT NOT NULL DEFAULT 'Active'",
};

const STAFF_COLUMNS = {
  notes: 'TEXT',
  user_id: 'TEXT',
};

const FLAT_COLUMNS = {
  due_date: 'TEXT',
  payment_qr_slot: "TEXT CHECK (payment_qr_slot IN ('1', '2'))",
};

function columnsOf(db, table) {
  return db.prepare(`PRAGMA table_info(${table})`).all().map((column) => column.name);
}

function addColumns(db, table, wanted) {
  const present = columnsOf(db, table);
  for (const [name, type] of Object.entries(wanted)) {
    if (!present.includes(name)) {
      db.exec(`ALTER TABLE ${table} ADD COLUMN ${name} ${type}`);
    }
  }
}

function hasAdminRole(db) {
  const row = db
    .prepare("SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'users'")
    .get();
  return String(row?.sql ?? '').includes("'admin'");
}

function rebuildUsers(db) {
  const present = columnsOf(db, 'users');
  const copy = [
    'id', 'full_name', 'email', 'phone', 'role', 'flat_number', 'staff_role',
    'address', 'aadhar_number', 'join_date', 'emergency_contact', 'members',
    'notes', 'status', 'password_hash', 'is_active', 'created_at',
  ].filter((name) => present.includes(name));

  db.exec('PRAGMA foreign_keys = OFF;');
  db.exec('ALTER TABLE users RENAME TO users_old;');
  db.exec(USERS_DDL);
  db.exec(
    `INSERT INTO users (${copy.join(', ')}) SELECT ${copy.join(', ')} FROM users_old`,
  );
  db.exec('DROP TABLE users_old;');
  db.exec('CREATE INDEX IF NOT EXISTS idx_users_role ON users (role);');
  db.exec('PRAGMA foreign_keys = ON;');
}

/** Keeps is_active in step with the new status column. */
function syncStatus(db) {
  db.exec("UPDATE users SET status = 'Active' WHERE status IS NULL OR status = ''");
  db.exec("UPDATE users SET status = 'Blocked' WHERE is_active = 0 AND status = 'Active'");
  db.exec("UPDATE users SET is_active = CASE WHEN status = 'Active' THEN 1 ELSE 0 END");
}

const RENT_COLUMNS = {
  screenshot_url: 'TEXT',
  submitted_at: 'TEXT',
};

export function migrate(db) {
  addColumns(db, 'users', USER_COLUMNS);
  addColumns(db, 'staff', STAFF_COLUMNS);
  addColumns(db, 'flats', FLAT_COLUMNS);
  // QR selection is manual per flat; flats saved before the column
  // existed get QR 1 until the admin/owner changes them.
  db.exec("UPDATE flats SET payment_qr_slot = '1' WHERE payment_qr_slot IS NULL");
  addColumns(db, 'rent_payments', RENT_COLUMNS);
  db.exec(`CREATE TABLE IF NOT EXISTS leaving_requests (
    id           TEXT PRIMARY KEY,
    flat_number  TEXT NOT NULL,
    tenant_name  TEXT,
    user_id      TEXT,
    leaving_date TEXT NOT NULL,
    reason       TEXT,
    phone        TEXT,
    status       TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Approved', 'Rejected')),
    created_at   TEXT NOT NULL DEFAULT (datetime('now'))
  )`);
  db.exec(`CREATE TABLE IF NOT EXISTS light_bills (
    id           TEXT PRIMARY KEY,
    image_url    TEXT NOT NULL,
    note         TEXT,
    uploaded_by  TEXT,
    staff_name   TEXT,
    status       TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Approved')),
    created_at   TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at   TEXT
  )`);
  db.exec(`CREATE TABLE IF NOT EXISTS notifications (
    id         TEXT PRIMARY KEY,
    user_id    TEXT NOT NULL,
    type       TEXT NOT NULL,
    title      TEXT NOT NULL,
    body       TEXT,
    is_read    INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
  )`);
  db.exec(`CREATE TABLE IF NOT EXISTS device_tokens (
    token      TEXT PRIMARY KEY,
    user_id    TEXT NOT NULL,
    platform   TEXT,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
  )`);
  db.exec(`CREATE TABLE IF NOT EXISTS app_settings (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
  )`);

  if (!hasAdminRole(db)) rebuildUsers(db);

  syncStatus(db);
}
