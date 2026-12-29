-- Sadguru Building Management — database schema
-- Same fields as the admin panel: flats, rent, staff, water, complaints,
-- expenses, parking, visitors, vendors, notices, users.

CREATE TABLE IF NOT EXISTS users (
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
);

CREATE TABLE IF NOT EXISTS flats (
  id               TEXT PRIMARY KEY,
  flat_number      TEXT NOT NULL UNIQUE,
  flat_type        TEXT NOT NULL DEFAULT '2 BHK',
  tenant_name      TEXT,
  phone            TEXT,
  aadhar_number    TEXT,
  emergency_contact TEXT,
  monthly_rent     INTEGER NOT NULL DEFAULT 0,
  security_deposit INTEGER NOT NULL DEFAULT 0,
  check_in_date    TEXT,
  lease_end_date   TEXT,
  due_date         TEXT,                    -- rent due date set by the admin for this flat
  payment_qr_slot  TEXT CHECK (payment_qr_slot IN ('1', '2')), -- UPI QR selected by admin/owner for this flat (manual, no auto split)
  members          TEXT,
  status           TEXT NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Vacant', 'Pending')),
  notes            TEXT,
  created_at       TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS rent_payments (
  id           TEXT PRIMARY KEY,
  flat_number  TEXT NOT NULL,
  period       TEXT NOT NULL,              -- YYYY-MM
  amount       INTEGER NOT NULL,
  status       TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Paid', 'Overdue')),
  method       TEXT,                       -- Cash | Card | UPI
  paid_date    TEXT,
  txn_id       TEXT,
  receipt_no   TEXT,
  notes        TEXT,
  screenshot_url TEXT,
  submitted_at TEXT,
  created_at   TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE (flat_number, period)
);

CREATE TABLE IF NOT EXISTS light_bills (
  id           TEXT PRIMARY KEY,
  image_url    TEXT NOT NULL,
  note         TEXT,
  uploaded_by  TEXT,
  staff_name   TEXT,
  status       TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Approved')),
  created_at   TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at   TEXT
);

CREATE TABLE IF NOT EXISTS notifications (
  id         TEXT PRIMARY KEY,
  user_id    TEXT NOT NULL,
  type       TEXT NOT NULL,
  title      TEXT NOT NULL,
  body       TEXT,
  is_read    INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS device_tokens (
  token      TEXT PRIMARY KEY,
  user_id    TEXT NOT NULL,
  platform   TEXT,
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS complaints (
  id           TEXT PRIMARY KEY,
  flat_number  TEXT NOT NULL,
  tenant_name  TEXT,
  category     TEXT NOT NULL DEFAULT 'Other',
  priority     TEXT NOT NULL DEFAULT 'Medium' CHECK (priority IN ('Low', 'Medium', 'High')),
  description  TEXT NOT NULL,
  status       TEXT NOT NULL DEFAULT 'Open' CHECK (status IN ('Open', 'In Progress', 'Closed')),
  photo_url    TEXT,
  created_at   TEXT NOT NULL DEFAULT (datetime('now')),
  updated_at   TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS notices (
  id         TEXT PRIMARY KEY,
  title      TEXT NOT NULL,
  content    TEXT NOT NULL,
  is_pinned  INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS staff (
  id              TEXT PRIMARY KEY,
  name            TEXT NOT NULL,
  role            TEXT NOT NULL,
  phone           TEXT,
  aadhar_number   TEXT,
  monthly_salary  INTEGER NOT NULL DEFAULT 0,
  employment_type TEXT NOT NULL DEFAULT 'FullTime',
  join_date       TEXT,
  address         TEXT,
  notes           TEXT,
  user_id         TEXT,                    -- login of this staff member, if any
  is_active       INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS expenses (
  id          TEXT PRIMARY KEY,
  expense_date TEXT NOT NULL,
  category    TEXT NOT NULL,
  description TEXT,
  amount      INTEGER NOT NULL DEFAULT 0,
  has_bill    INTEGER NOT NULL DEFAULT 0,
  notes       TEXT,
  created_at  TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS water_bills (
  id         TEXT PRIMARY KEY,
  month      TEXT NOT NULL,               -- YYYY-MM
  units      INTEGER NOT NULL DEFAULT 0,
  amount     INTEGER NOT NULL DEFAULT 0,
  due_date   TEXT,
  status     TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Paid', 'Pending'))
);

CREATE TABLE IF NOT EXISTS water_tankers (
  id             TEXT PRIMARY KEY,
  entry_date     TEXT NOT NULL,
  tanker_size    INTEGER NOT NULL DEFAULT 0,   -- litres
  supplier_name  TEXT,
  driver_name    TEXT,
  amount         INTEGER NOT NULL DEFAULT 0,
  payment_status TEXT NOT NULL DEFAULT 'Pending' CHECK (payment_status IN ('Paid', 'Pending')),
  created_by     TEXT
);

CREATE TABLE IF NOT EXISTS parking_slots (
  id             TEXT PRIMARY KEY,
  slot_number    TEXT NOT NULL UNIQUE,
  location       TEXT,
  vehicle_number TEXT,
  owner_name     TEXT,
  flat_number    TEXT,
  monthly_charge INTEGER NOT NULL DEFAULT 0,
  allocated_date TEXT
);

CREATE TABLE IF NOT EXISTS visitors (
  id             TEXT PRIMARY KEY,
  name           TEXT NOT NULL,
  phone          TEXT,
  vehicle_number TEXT,
  flat_number    TEXT,
  purpose        TEXT,
  staff_name     TEXT,
  check_in       TEXT NOT NULL DEFAULT (datetime('now')),
  check_out      TEXT
);

CREATE TABLE IF NOT EXISTS vendors (
  id              TEXT PRIMARY KEY,
  name            TEXT NOT NULL,
  category        TEXT,
  phone           TEXT,
  contract_amount INTEGER NOT NULL DEFAULT 0,
  contract_start  TEXT,
  contract_end    TEXT,
  description     TEXT,
  is_active       INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS leaving_requests (
  id           TEXT PRIMARY KEY,
  flat_number  TEXT NOT NULL,
  tenant_name  TEXT,
  user_id      TEXT,
  leaving_date TEXT NOT NULL,
  reason       TEXT,
  phone        TEXT,
  status       TEXT NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Approved', 'Rejected')),
  created_at   TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS app_settings (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_rent_flat_period ON rent_payments (flat_number, period);
CREATE INDEX IF NOT EXISTS idx_rent_period ON rent_payments (period);
CREATE INDEX IF NOT EXISTS idx_complaints_flat ON complaints (flat_number, status);
CREATE INDEX IF NOT EXISTS idx_users_role ON users (role);
CREATE INDEX IF NOT EXISTS idx_visitors_checkin ON visitors (check_in);
