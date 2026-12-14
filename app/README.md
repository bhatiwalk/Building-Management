# Sadguru Building Management

One backend, three apps and an admin panel. Same data model as the live admin panel.

## Folders

```
backend/                    API server (Node 22+, no npm packages) + admin panel
  admin/                    ADMIN PANEL (plain HTML + JS, no build step)
    index.html              admin login
    panel.html              panel shell (sidebar + pages)
    assets/admin.css        panel styles
    assets/panel.js         panel logic: flats, members, staff, owners,
                            rent, complaints, notices, visitors, tankers, reports
  src/
    server.js               HTTP server (serves /admin, the app and the API)
    config.js               port, secret, database path, folders
    routes.js               all route groups
    db/                     schema.sql, migrate.js, connection, seed data
    http/                   router, JSON helpers, static files, CORS
    middleware/             bearer token check
    models/                 one file per table (SQL only)
    modules/
      auth/                 logins for admin, tenant, caretaker, owner + register
      admin/                every admin panel endpoint
      tenant/               flat member app data
      staff/                caretaker app data
      owner/                building owner app data
      public/               flat list for the registration page
      shared/               JSON mapping helpers
    utils/                  jwt, password, ids, validation
  scripts/api-smoke.sh      43 API checks
  data/sadguru.db           SQLite file (created on first run)

app/                        WEB APP (plain HTML + JS), served by the backend
  index.html                login: Member / Staff / Owner tabs
  register.html             new flat member registration
  home.html                 member home
  rent.html                 my rent (year list, payments)
  complaints.html           my complaints + new complaint
  notices.html              building notices
  profile.html              my flat details + logout
  staff.html                staff app: today, complaints, visitors, tanker
  assets/css/app.css
  assets/js/                api, ui, i18n, login, register, home, rent,
                            complaints, notices, profile, staff

mobile/                     FLUTTER APP (member, caretaker and owner logins)
  lib/
    main.dart               picks the screen by saved role
    core/                   api client, config, session, theme, strings, format
    models/                 user, summary, rent, complaint, notice, staff, owner
    screens/
      login_screen.dart     role tabs + login + register link
      register_screen.dart  new flat member registration
      tenant_shell.dart     5 tabs: home, rent, repairs, notices, profile
      tenant/               the five member tabs
      staff_screen.dart     staff: today, complaints, visitors, tanker
      admin/                  owner: full admin panel in the app (all modules)
    widgets/                header, badge, stat tile, button, language switch

docs/                       API and structure notes
```

## Run — step by step

### 1. Admin panel (npm)

```bash
cd backend
npm start
```

Then open **http://127.0.0.1:4000/admin/**

The same server also serves the web app:
- Member app: http://127.0.0.1:4000/
- Register: http://127.0.0.1:4000/register.html
- Staff: http://127.0.0.1:4000/staff.html
- Owner: same admin panel at http://127.0.0.1:4000/admin/ (owner login, full access)

If port 4000 is busy, stop the other server (Ctrl+C) or use another port:
`PORT=4001 npm start` (Git Bash) or `set PORT=4001 && npm start` (cmd).

### 2. Flutter app

Keep the backend running in the first window. Open a second window:

```bash
cd mobile
flutter pub get
flutter run -d chrome        # browser
flutter run -d windows       # Windows desktop
flutter run                  # Android emulator or phone
```

The app uses `127.0.0.1:4000` on web and Windows, and `10.0.2.2:4000` on the
Android emulator. For a real phone, pass your computer's address:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.5:4000
```

The phone and the computer must be on the same Wi-Fi, and the firewall must
allow port 4000.

## Demo logins (first run)

| App | Email | Password |
|---|---|---|
| Admin panel | admin@sadguru.local | Admin@123 |
| Member (flat 303) | faraz@sadguru.local | Tenant@123 |
| Staff | caretaker@sadguru.local | Care@123 |
| Owner | owner@sadguru.local | Owner@123 |

A login works only in its own app. The panel answers a caretaker login with
"This login belongs to a caretaker. Use the right app."

## New member registration

1. Open the member app and tap **Create an account** (`/register.html`).
2. The member fills name, email, phone, flat, members, password.
3. The login is saved as **Pending** and cannot sign in yet.
4. The admin opens **Dashboard → New member requests** and presses **Approve**.
5. The member can log in with the same email and password.

The admin can also create members, staff and owners directly, with all fields
(aadhaar, family members, rent, deposit, check-in, lease end, salary,
employment type, join date, address, notes).

## Check the API

```bash
cd backend
npm start                     # window 1
bash scripts/api-smoke.sh     # window 2 (uses port 4100 by default)
```

Use `BASE=http://127.0.0.1:4000 bash scripts/api-smoke.sh` to test the server
on port 4000.

### Check every login

```bash
cd backend
BASE=http://127.0.0.1:4000 node scripts/login-flow-test.mjs
```

It checks the demo logins for admin, flat member, caretaker and owner, then
registers/creates a member, staff and owner login in the admin panel, approves
them, and confirms each one can log in only on its own app. It also checks
pending/rejected/blocked logins and removes every row it creates.

## Reset the demo data

```bash
cd backend
npm run seed
```

## Notes

- Database: SQLite at `backend/data/sadguru.db`.
- Old databases get the new columns and the admin login on boot (`db/migrate.js`).
- Passwords: scrypt hash. Tokens: JWT (HS256), 12 hours.
- Set `JWT_SECRET` before you put this on a server.
- CORS is open (`*`) for development. Set your real origin before deploy.
