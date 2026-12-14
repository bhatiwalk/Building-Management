# API

Base URL: `http://127.0.0.1:4000`

All answers are JSON. Errors look like:

```json
{ "error": "Wrong email or password", "details": null }
```

A field error adds `details.fields`:

```json
{ "error": "Please check the highlighted fields", "details": { "fields": { "email": "Email is required" } } }
```

Roles: `admin`, `owner`, `caretaker`, `tenant`. Each route group checks the role.

## Health

`GET /api/health` → `{ "ok": true, "users": 5, "time": "..." }`

## Login and registration

| Method | Path | Body | Role |
|---|---|---|---|
| POST | `/api/auth/admin/login` | `{ "email": "...", "password": "..." }` | admin |
| POST | `/api/auth/tenant/login` | same | tenant |
| POST | `/api/auth/caretaker/login` | same | caretaker |
| POST | `/api/auth/owner/login` | same | owner |
| POST | `/api/auth/register` | `{ "fullName", "email", "phone", "password", "flatNumber", "members", "emergencyContact" }` | public |
| GET | `/api/auth/me` | token | any |
| GET | `/api/public/flats` | — | public |

Answer of a login:

```json
{
  "token": "eyJ...",
  "tokenType": "Bearer",
  "expiresIn": 43200,
  "user": {
    "id": "...", "fullName": "Faraz Shaikh", "email": "faraz@sadguru.local",
    "phone": "9668575986", "role": "tenant", "flatNumber": "303",
    "staffRole": null, "status": "Active"
  }
}
```

Registration answer: `201` with
`{ "message": "Your request is sent...", "user": { "status": "Pending" } }`.
A pending login gets `401` "Your request is still waiting for approval." until
the admin approves it.

Status codes: `200` ok, `201` created, `400` bad field, `401` wrong login or
expired token, `403` wrong role, `404` not found.

## Flat member (`role: tenant`)

Every answer is limited to the flat of the login.

| Method | Path | Answer |
|---|---|---|
| GET | `/api/tenant/summary` | tenant, flat, current rent, counts |
| GET | `/api/tenant/profile` | tenant and flat details |
| GET | `/api/tenant/rent?year=2026` | paid, pending, month list |
| POST | `/api/tenant/rent/:period/pay` | raw image body + `x-payment-method: UPI`; keeps the bill Pending/Overdue and sets `submittedAt` for admin approval |
| GET | `/api/tenant/notices` | pinned first |
| GET | `/api/tenant/complaints` | own complaints |
| POST | `/api/tenant/complaints` | `{ "category", "priority", "description" }` |

## Caretaker (`role: caretaker`)

| Method | Path | Answer |
|---|---|---|
| GET | `/api/caretaker/summary` | staff details, flats, complaints, visitors, tankers, notices |
| GET | `/api/caretaker/profile` | staff details |
| GET | `/api/caretaker/complaints` | all complaints |
| PUT | `/api/caretaker/complaints/:id` | `{ "status": "Open" \| "In Progress" \| "Closed" }` |
| GET | `/api/caretaker/visitors` | last 200 entries |
| POST | `/api/caretaker/visitors` | `{ "name", "phone", "flatNumber", "purpose" }` |
| PUT | `/api/caretaker/visitors/:id/checkout` | sets check-out time |
| GET | `/api/caretaker/tankers` | tanker history |
| POST | `/api/caretaker/tankers` | `{ "tankerSize", "supplierName", "driverName", "amount", "paymentStatus" }` |
| GET | `/api/caretaker/notices` | notices |

## Building owner (`role: owner`)

| Method | Path | Answer |
|---|---|---|
| GET | `/api/owner/summary` | rent, flats, complaints, staff count, pending members, notices |
| GET | `/api/owner/flats` | flats with this month rent |
| GET | `/api/owner/rent?year=2026` | payments and report |
| GET | `/api/owner/complaints` | all complaints |
| GET | `/api/owner/staff` | staff list |
| GET | `/api/owner/notices` | notices |
| GET | `/api/owner/report?year=2026` | month by month report |

## Admin panel (`role: admin`)

| Method | Path | Body / answer |
|---|---|---|
| GET | `/api/admin/summary` | dashboard numbers and pending members |
| GET | `/api/admin/options` | flats, types, statuses, roles, methods |
| GET/POST | `/api/admin/flats` | flat fields (with `dueDate`) |
| PUT/DELETE | `/api/admin/flats/:id` | flat fields |
| PUT | `/api/admin/rent-due-dates` | `{ "dueDates": [{ "flatNumber": "303", "dueDate": "2026-12-10" }] }` sets the rent due date of each flat |
| GET/POST | `/api/admin/tenants` | `{ fullName, email, phone, password, flatNumber, aadharNumber, members, emergencyContact, checkInDate, leaseEndDate, monthlyRent, status, address, notes }` |
| PUT/DELETE | `/api/admin/tenants/:id` | same, password optional |
| POST | `/api/admin/tenants/:id/approve` | sets the login Active and the flat Active |
| GET/POST | `/api/admin/staff` | `{ name, role, phone, aadharNumber, monthlySalary, employmentType, joinDate, address, notes, isActive, email, password }` |
| PUT/DELETE | `/api/admin/staff/:id` | same; `email` + `password` create or change the caretaker login |
| GET/POST | `/api/admin/owners` | `{ fullName, email, phone, password, address, aadharNumber, status }` |
| PUT/DELETE | `/api/admin/owners/:id` | same |
| GET | `/api/admin/rent?period=2026-12` | payments for one month |
| POST | `/api/admin/rent/generate` | `{ "period": "2026-12" }` creates missing bills |
| PUT | `/api/admin/rent/:id` | `{ "status": "Paid", "method": "UPI", "paidDate": "2026-12-04" }` |
| DELETE | `/api/admin/rent/:id` | removes one bill |
| GET | `/api/admin/complaints?status=Open` | complaints |
| PUT | `/api/admin/complaints/:id` | `{ "status": "Closed" }` |
| GET/POST | `/api/admin/notices` | `{ title, content, isPinned }` |
| DELETE | `/api/admin/notices/:id` | — |
| GET/POST | `/api/admin/visitors` | `{ name, phone, vehicleNumber, flatNumber, purpose }` |
| PUT | `/api/admin/visitors/:id/checkout` | — |
| DELETE | `/api/admin/visitors/:id` | — |
| GET/POST | `/api/admin/tankers` | `{ entryDate, tankerSize, supplierName, driverName, amount, paymentStatus }` |
| DELETE | `/api/admin/tankers/:id` | — |
| GET | `/api/admin/reports?year=2026` | rent, tankers, occupancy, complaints |
| GET | `/api/admin/reports?period=YYYY-MM` | monthly income/expense summary, net balance, pending alerts |
| GET | `/api/admin/water` | water page: bills + tankers for the month |
| GET/POST | `/api/admin/users` | Users & Access: list (with stats) and create logins |
| PUT | `/api/admin/users/:id` | change role, status, flat link (password optional) |
| POST | `/api/admin/users/:id/toggle` | block / unblock a login |
| DELETE | `/api/admin/users/:id` | delete a login (last admin and self are protected) |
| POST | `/api/admin/complaints` | register a complaint from the panel |
| GET/POST | `/api/admin/expenses?period=YYYY-MM` | `{ expenseDate, category, description, amount, hasBill, notes }` |
| PUT/DELETE | `/api/admin/expenses/:id` | same |
| GET/POST | `/api/admin/water-bills` | `{ month, units, amount, dueDate, status }` |
| PUT/DELETE | `/api/admin/water-bills/:id` | same |
| GET/POST | `/api/admin/parking` | `{ slotNumber, location, vehicleNumber, ownerName, flatNumber, monthlyCharge, allocatedDate }` |
| PUT/DELETE | `/api/admin/parking/:id` | same |
| GET/POST | `/api/admin/vendors` | `{ name, category, phone, contractAmount, contractStart, contractEnd, description, isActive }` |
| PUT/DELETE | `/api/admin/vendors/:id` | same |

Fixed lists:

- Rent due date: set by the admin for each flat. The day of the date is used for every month. Empty: no due date, so the apps show "No due date set". The days are counted from today.
- Flat types: 1 BHK, 2 BHK, 3 BHK, 4 BHK, Shop, Office
- Flat status: Active, Vacant, Pending
- Staff roles: Watchman, Cleaner, Plumber, Electrician, Manager, Gardener, Other
- Employment: FullTime, PartTime, Contract
- Complaint status: Open, In Progress, Closed
- Payment method: Cash, Card, UPI. A flat member uploads a payment screenshot; the rent stays Pending/Overdue (with `submittedAt`) until the admin approves it with one of these methods. Approving or collecting a payment also creates next month's bill for that flat and rolls the flat's stored rent due date forward to that next month (same day). Example: due date 2026-12-02, December bill paid -> due date 2027-01-02. The roll never moves backwards.
- Light bill photo: staff uploads it from the staff app (`POST /api/caretaker/light-bill`, raw image, optional `?note=`). It stays `Pending` in the Light Bills module (`/api/admin/light-bills`) until admin/owner approves it (`PUT` status `Approved`); rejecting deletes the upload.
- Login status: Pending, Active, Blocked
