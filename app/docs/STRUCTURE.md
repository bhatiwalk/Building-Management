# Structure

## Four front doors, one backend

| App | URL | Login endpoint | Role |
|---|---|---|---|
| Admin panel | `/admin/` | `/api/auth/login` | `admin`, `owner` |
| Member app | `/` | `/api/auth/tenant/login` | `tenant` |
| Caretaker app | `/staff.html` | `/api/auth/caretaker/login` | `caretaker` |

The owner uses the admin panel with the same full access as the admin.
There is no separate owner app anymore.

The role sits on the user row and is checked on every request. A member
request can only read the flat on its own user row.

The Flutter app serves the same three roles with role tabs on one login screen.

## Data model (same fields as the admin panel)

| Table | Main fields |
|---|---|
| users | full_name, email, phone, role, flat_number, staff_role, address, aadhar_number, join_date, emergency_contact, members, notes, status, password_hash, is_active |
| flats | flat_number, flat_type, tenant_name, phone, aadhar_number, emergency_contact, monthly_rent, security_deposit, check_in_date, lease_end_date, members, status, notes |
| rent_payments | flat_number, period (YYYY-MM), amount, status, method, paid_date, txn_id, receipt_no, notes |
| complaints | flat_number, tenant_name, category, priority, description, status, photo_url |
| notices | title, content, is_pinned |
| staff | name, role, phone, aadhar_number, monthly_salary, employment_type, join_date, address, notes, user_id (caretaker login) |
| expenses | expense_date, category, description, amount, has_bill, notes |
| water_bills | month, units, amount, due_date, status |
| water_tankers | entry_date, tanker_size, supplier_name, driver_name, amount, payment_status |
| parking_slots | slot_number, location, vehicle_number, owner_name, flat_number, monthly_charge |
| visitors | name, phone, vehicle_number, flat_number, purpose, staff_name, check_in, check_out |
| vendors | name, category, phone, contract_amount, contract_start, contract_end, is_active |

One rent row per flat per month (`UNIQUE (flat_number, period)`), so the same
month cannot be collected twice.

## Roles and fields

| Person | Login row (users) | Record |
|---|---|---|
| Flat member | role `tenant`, flat_number, members, emergency_contact, address | the flat row: rent, deposit, check-in, lease end, aadhaar |
| Caretaker / staff | role `caretaker`, staff_role, join_date | the staff row: salary, employment type, aadhaar, address, notes |
| Building owner | role `owner`, address, aadhaar_number | — |
| Admin | role `admin` | — |

A staff member gets a caretaker login only when the admin fills the email and
password fields in the staff form.

## Registration flow

```
member fills register.html
  → POST /api/auth/register
      auth.service.registerAccount
      users row with status = 'Pending'
      answer: 201 "Your request is sent"
  → admin panel: Dashboard → New member requests → Approve
      POST /api/admin/tenants/:id/approve
      users.status = 'Active', flat.status = 'Active', tenant_name set
  → member logs in with the same email and password
```

## Request flow

```
app (browser or Flutter)
  → POST /api/auth/tenant/login
      auth.controller → auth.service → user.model → users table
      answer: token + user
  → GET /api/tenant/summary  (Authorization: Bearer <token>)
      middleware/auth (token → user, role check)
      tenant.controller → tenant.service → models → tables
      answer: only the flat of this login
```

The admin panel works the same way: `panel.js` calls `/api/admin/...` with the
admin token from `localStorage`.

## Layers

- `http/` — router, JSON in and out, static files, CORS. No business rules.
- `middleware/` — token check and role check.
- `modules/` — one folder per area: routes, controller, service.
  - `admin/` holds the panel logic; `staff/` and `owner/` reuse it where the
    answer is the same.
- `models/` — SQL only, one file per table.
- `db/` — schema, migrations (new columns, admin role), connection, seed.

## Web app pages

| File | Shows |
|---|---|
| `index.html` | login with Member / Caretaker / Owner tabs |
| `register.html` | new flat member request |
| `home.html` | rent card, notice and complaint counts, quick actions, latest notice |
| `rent.html` | year list, paid and pending totals, month by month |
| `complaints.html` | own complaints and the new complaint form |
| `notices.html` | all notices |
| `profile.html` | login details and flat details |
| `staff.html` | caretaker: today, complaints, visitors, tanker |

## Flutter screens

| File | Shows |
|---|---|
| `screens/login_screen.dart` | role tabs, login, create account link |
| `screens/register_screen.dart` | registration form with the flat list |
| `screens/tenant_shell.dart` | 5 tabs for the member |
| `screens/tenant/*` | home, rent, complaints, notices, profile |
| `screens/staff_screen.dart` | caretaker tabs |
| `screens/admin/*` | owner: full admin panel in the app (all modules) |

## Next steps

1. Receipt PDF and photo upload for complaints.
2. Push notices to the phones.
3. Expenses and parking pages in the admin panel.
4. Reports export to Excel.
