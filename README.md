# 🏢 Sadguru Building Management — Project Info

> ASP.NET Core MVC (.NET 8) · EF Core + SQLite · ASP.NET Identity · Marathi + English UI
> **Version:** Demo 1.0 · **Developed by Microkernel IT Services**

---

## 1. Tech Stack (Tech जी वापरली आहे) ✨

| Layer | Technology | Version |
|---|---|---|
| **Framework** | ASP.NET Core MVC | .NET 8 (net8.0) |
| **Language** | C# | 12 (ImplicitUsings, Nullable enable) |
| **Database** | SQLite (local file) | via EF Core 8 |
| **ORM** | Entity Framework Core | 8.0.* |
| **Identity** | Microsoft.AspNetCore.Identity + EntityFrameworkCore + UI | 8.0.* |
| **Frontend** | Razor Views + Bootstrap | Bootstrap 5 (local wwwroot/lib) |
| **Icons** | Bootstrap Icons | 1.11.3 (CDN) |
| **JS** | jQuery + jQuery Validation | local wwwroot/lib |
| **Fonts** | Noto Sans Devanagari (Marathi) | Google Fonts CDN |
| **Language UI** | मराठी + English (Hinglish) | — |

---

## 2. Project Location & Running 🚀

| Item | Details |
|---|---|
| **Project folder** | `D:\Building Management\BuildingManagement` |
| **Solution file** | `BuildingManagement.csproj` |
| **Local URL (http)** | `http://localhost:5123` |
| **Local URL (https)** | `https://localhost:7252;http://localhost:5123` |
| **Environment** | Development (by default) |
| **Run command** | `dotnet run` (folder मध्ये) or `dotnet run --urls http://localhost:5123` |
| **Build command** | `dotnet build` |
| **Test command** | `dotnet test tests/BuildingManagement.Tests` |
| **Setup** | आधी install: [.NET 8 SDK](https://dotnet.microsoft.com/download) (9.x SDK compatible आहे) |

> ⚠️ **Note:** ही app **server-side (MVC)** आहे — Netlify सारख्या **static hosting** वर चालत नाही. Deploy: **Azure App Service / Railway / Render** वापरावा.

---

## 3. Database — SQLite 💾

| Item | Details |
|---|---|
| **Database type** | SQLite (file-based, no server needed) |
| **DB file** | `D:\Building Management\BuildingManagement\buildingmanagement.db` |
| **Connection string** | `Data Source=buildingmanagement.db` (Program.cs मध्ये; appsettings मधून Configurable) |
| **Provider** | `Microsoft.EntityFrameworkCore.Sqlite` |
| **DB create method** | `DbInitializer.MigrateAsync()` — EF Core migrations, startup वर auto apply (Program.cs) |
| **Seeding** | `DbSeeder.cs` — roles + पहिला Admin नेहमी; demo data फक्त `Seed:DemoData = true` असेल तर (Development) |
| **Migrations** | `Data\Migrations\` — Model बदलल्यावर नवीन migration add करा (खाली बघा) |

### 🔄 Migrations वापरणे

Model मध्ये बदल केल्यावर (नवीन property, नवीन table) — DB delete न करता schema update होतो:

```bash
dotnet ef migrations add <ChangeName> --output-dir Data/Migrations
```

पुढच्या `dotnet run` वर migration आपोआप apply होते. Manual apply हवं असल्यास:

```bash
dotnet ef database update
```

> **जुनी DB (EnsureCreated काळातली)?** काळजी नाही — `DbInitializer` ती ओळखून initial migration ला *baseline* म्हणून mark करते, त्यामुळे जुना data तसाच राहतो.
>
> ⚠️ Migration add करायला विसरलात तर `Migrated_schema_matches_the_current_model` हा test fail होऊन सांगेल.

### 🗂 Database Tables (Entities)
| Table | Purpose |
|---|---|
| `AspNetUsers` / `AspNetRoles` / `AspNetUserRoles` | Identity — users (Admin/Staff/Tenant) |
| `Flats` | Flat + किरायेदार माहिती |
| `Staff` | कर्मचारी |
| `SalarySheets` | मासिक पगार (deductions, paid/pending) |
| `WaterTankers` | पाणी टँकर entries |
| `MunicipalWaterBills` | Municipal पाणी बिल |
| `Complaints` | तक्रारी (status, priority) |
| `Expenses` | खर्च (category-wise). Tanker Paid केल्यावर येथे एक linked row येते (`WaterTankerId`) — Pending केल्यास निघून जाते |
| `RentPayments` | भाडे जमा (per flat per month) |
| `ParkingSlots` | Parking slot allocation |
| `Visitors` | Visitor log (check-in/out) |
| `Vendors` | ठेकेदार/विक्रेते |
| `Notices` | Notice Board |

### 🔑 DB Access
- **GUI tool to open DB:** **DB Browser for SQLite** (free) — https://sqlitebrowser.org → Open the `.db` file.
- **CLI:** `sqlite3 buildingmanagement.db` (उपलब्ध असल्यास).

---

## 4. Login Credentials 🔐 (Demo Users)

| Role | Username / Email | Password | काय दिसतं |
|---|---|---|---|
| 👑 **Admin** | `admin@building.com` | `Admin@123` | सगळं काही — Dashboard, Flats, Rent, Staff, Water, Expenses, Reports, Parking, Visitors, Vendors, Notices |
| 🛠 **Staff** | `staff@building.com` | `Staff@123` | फक्त तक्रारी, Visitors, Notice Board (पैसा data नाही) |
| 🏠 **Tenant (Flat 101)** | `tenant101@building.com` | `Tenant@101` | फक्त स्वतःचं Flat 101 — माझं भाडे, माझ्या तक्रारी, notices |
| 🏠 **Tenant (Flat 102)** | `tenant102@building.com` | `Tenant@102` | फक्त Flat 102 |
| 🏠 **Tenant (Flat 201)** | `tenant201@building.com` | `Tenant@201` | फक्त Flat 201 |
| 🏠 **Tenant (Flat 202)** | `tenant202@building.com` | `Tenant@202` | फक्त Flat 202 |
| 🏠 **Tenant (Flat 301)** | `tenant301@building.com` | `Tenant@301` | फक्त Flat 301 |
| 🏠 **Tenant (Flat 302)** | `tenant302@building.com` | `Tenant@302` | फक्त Flat 302 |

> ⚠️ हे demo logins **फक्त Development मध्ये** तयार होतात (`Seed:DemoData = true`).
> Production मध्ये (`ASPNETCORE_ENVIRONMENT=Production`) यातला **एकही तयार होत नाही** — फक्त एक Admin login बनते (बघा § 11).
> Pattern: `tenant{flat}@building.com` / `Tenant@{flat}` — प्रत्येक tenant फक्त स्वतःचं flat पाहू शकतो.

---

## 5. Modules / Features 📦

| Module | Controller | URL Path | Role |
|---|---|---|---|
| **Login / Logout** | AccountController | `/Account/Login` | All |
| **Dashboard** | DashboardController | `/Dashboard` | 👑 Admin |
| **Flats** | FlatsController | `/Flats` | 👑 Admin |
| **Rent Collection** | RentController | `/Rent` | 👑 Admin |
| **Rent Receipt (print)** | RentController | `/Rent/Receipt/{id}` | 👑 Admin |
| **Staff** | StaffController | `/Staff` | 👑 Admin |
| **Salary Sheets** | SalariesController | `/Salaries` | 👑 Admin |
| **Salary Slip (print)** | SalariesController | `/Salaries/Slip/{id}` | 👑 Admin |
| **Water** | WaterController | `/Water` | 👑 Admin |
| **Complaints** | ComplaintsController | `/Complaints` | 👑 Admin |
| **Expenses** | ExpensesController | `/Expenses` | 👑 Admin |
| **Parking** | ParkingController | `/Parking` | 👑 Admin |
| **Visitors** | VisitorsController | `/Visitors` | 👑 Admin |
| **Vendors** | VendorsController | `/Vendors` | 👑 Admin |
| **Notice Board** | NoticesController | `/Notices` | 👑 Admin |
| **Monthly Report** | ReportsController | `/Reports` | 👑 Admin |
| **Users & Access** | UsersController | `/Users` | 👑 Admin |
| **Staff Portal** | StaffPortalController | `/StaffPortal` | 🛠 Staff |
| **Tenant Portal** | TenantPortalController | `/TenantPortal` | 🏠 Tenant |
| **My Receipt (print)** | TenantPortalController | `/TenantPortal/Receipt/{id}` | 🏠 Tenant |

---

## 6. Project Structure 🗂

```
D:\Building Management\BuildingManagement\
├── Program.cs                     # Startup + DI + Identity + DB config
├── BuildingManagement.csproj      # Packages
├── appsettings.json               # Connection string, Seed:*, logging
├── keys\                          # Data Protection keys (git मध्ये नाही)
├── buildingmanagement.db          # SQLite DB (auto-created)
├── Controllers\
│   ├── AccountController.cs       # Login/Logout
│   ├── DashboardController.cs
│   ├── FlatsController.cs
│   ├── RentController.cs          # Rent collection
│   ├── StaffController.cs
│   ├── SalariesController.cs
│   ├── WaterController.cs
│   ├── ComplaintsController.cs
│   ├── ExpensesController.cs
│   ├── ParkingController.cs
│   ├── VisitorsController.cs
│   ├── VendorsController.cs
│   ├── NoticesController.cs
│   ├── ReportsController.cs
│   ├── UsersController.cs         # Users & Access (logins, roles, block)
│   ├── StaffPortalController.cs   # Staff role
│   ├── TenantPortalController.cs  # Tenant role
│   └── HomeController.cs          # Role-based redirect
├── Data\
│   ├── ApplicationDbContext.cs    # DbContext + tables
│   ├── DbInitializer.cs           # Startup migration + legacy DB baseline
│   ├── DbSeeder.cs                # Roles + first Admin, demo data (dev only)
│   ├── SeedOptions.cs             # Seeding switches (Seed:* config)
│   └── Migrations\                # EF Core migrations
├── Models\
│   ├── ApplicationUser.cs         # Identity user (+FlatNumber, StaffRole)
│   ├── Flat.cs / Staff.cs / Water.cs
│   ├── Complaint.cs (Expense) / SalarySheet.cs / Operations.cs
│   ├── Enums.cs
│   └── ViewModels\                # DashboardViewModel etc.
├── Views\                         # All Razor views (Marathi UI)
├── wwwroot\
│   ├── css\site.css               # Custom theme (sidebar layout)
│   ├── css\print.css              # Print / PDF + receipt & slip styling
│   ├── js\site.js
│   └── lib\bootstrap + jquery     # Local frontend libs
├── tests\BuildingManagement.Tests\  # xUnit test project
│   ├── TestDatabase.cs            # In-memory SQLite fixture
│   ├── MigrationTests.cs          # Migrations + schema-drift guard
│   ├── EditActionTests.cs         # Edit actions (field preservation)
│   ├── UserManagementTests.cs     # Users & Access (roles, passwords, blocking)
│   ├── SeedingTests.cs            # Production vs demo seeding
│   ├── DeleteAndReportTests.cs    # Rent/Salary/Water delete + cash-basis report
│   ├── TenantReceiptTests.cs      # Tenant sees only their own receipt
│   ├── AmountInWordsTests.cs      # Lakh / crore spelling on receipts
│   └── ExistingBehaviourTests.cs  # Rent / Parking / Water regressions
└── Properties\launchSettings.json # Ports / profiles
```

---

## 6b. Tests 🧪

```bash
dotnet test tests/BuildingManagement.Tests
```

| File | काय तपासतं |
|---|---|
| `MigrationTests.cs` | सर्व tables तयार होतात, pending migration नाही, model आणि migrations एकसारखे आहेत, जुनी DB baseline होते आणि data टिकतो |
| `EditActionTests.cs` | नवीन Edit actions — fields update होतात आणि `CreatedAt` / `PostedAt` / `CheckIn` सारखी fields wipe होत नाहीत |
| `ExistingBehaviourTests.cs` | Rent MarkPaid/MarkPending, per-flat-per-month unique rule, Complaint resolve date, Parking release, Water tanker → Expense posting |
| `UserManagementTests.cs` | Users & Access — tenant/staff login तयार होणे, role बदल, password reset + rollback, block/unblock, शेवटचा Admin सुरक्षित राहणे |
| `DeleteAndReportTests.cs` | Rent / Salary / Water चे Delete, tanker सोबत त्याचा खर्चही निघणे, आणि Report मध्यе फक्त प्रत्यक्ष जमा भाडे उत्पन्न धरले जाणे |
| `TenantReceiptTests.cs` | रहिवासी फक्त स्वतःची पावती उघडू शकतो — दुसर्या फ्लॅटची नाही |
| `AmountInWordsTests.cs` | पावतीवरील अक्षरी रक्कम — लाख / कोटी गट, पैसे, rounding |

Tests खरी SQLite (in-memory) वापरतात, त्यामुळे unique index आणि migrations प्रत्यक्ष चालतात.

---

## 6c. Users & Access — नवीन tenant / staff ला login देणे 👤

`/Users` (फक्त Admin) — sidebar मध्ये **Settings → Users & Access**.

| काम | कसं |
|---|---|
| **नवीन रहिवासी आला** | `New Login` → Role = **Tenant** → Flat dropdown मधून त्याचा फ्लॅट निवडा → email + password द्या. तो login केल्यावर फक्त **त्याचाच** फ्लॅट बघू शकतो. |
| **नवीन कर्मचारी आला** | `New Login` → Role = **Staff** → Staff Role (Watchman / Sweeper …) निवडा. त्याला Staff Portal दिसतो, पैशाचा data नाही. |
| **दुसरा Admin हवा** | Role = **Admin** — सगळे modules दिसतात. |
| **Password विसरला** | `Edit` → *Reset Password* मध्ये नवीन password टाका (रिकामे सोडलं तर जुनाच राहतो). |
| **रहिवासी सोडून गेला** | 🔒 **Block** करा — login बंद होतो पण record राहतो. परत आला तर **Unblock**. |
| **कायमचं काढायचं** | 🗑 **Delete**. |
| **फ्लॅट / role बदलला** | `Edit` → Role किंवा Flat बदला. Tenant → Staff केल्यावर flat link आपोआप निघतो. |

**Safety rules (code मध्ये enforced):**
- Tenant login ला **flat अनिवार्य** — नाहीतर save होत नाही.
- स्वतःचं login स्वतः **block / delete करता येत नाही**.
- **शेवटचा Admin** block, delete किंवा demote होत नाही — system कधीच admin-less होत नाही.
- Blocked user ला login page वर स्पष्ट मराठी message दिसतो.
- नवीन password reject झाला (खूप छोटा) तर **जुना password तसाच चालू राहतो**.

> Flat आधी `/Flats` मध्ये तयार करा — मग तो dropdown मध्ये दिसेल.

---

## 6d. Print / PDF 🖨️

PDF साठी कुठलीही extra library नाही — **browser च PDF engine** आहे (`Ctrl+P` → *Save as PDF*). त्यामुळे मराठी मजकूर PDF मध्ये सुद्धा तसाच व्यवस्थित येतो.

| कुठून | काय मिळतं |
|---|---|
| `/Rent` → 🖨 button (Paid rows) | **भाडे पावती** — flat, किरायेदार, महिना, रक्कम, अक्षरी रक्कम, PAID शिक्का, सह्यांच्या जागा |
| `/TenantPortal` → "माझी पावती" | रहिवाशाची **स्वतःची** पावती (दुसऱ्याची `id` टाकली तरी उघडत नाही) |
| `/Salaries` → 🖨 button | **पगार पत्रक** — basic, deduction, net pay, अक्षरी रक्कम |
| `/Reports` → *PDF Download* | पूर्ण मासिक अहवाल (print मध्ये sidebar/buttons गायब होतात) |

`wwwroot/css/print.css` — A4 margins, sidebar/topbar/buttons लपवते, tables पानांमध्ये तुटत नाहीत, table headers प्रत्येक पानावर पुन्हा येतात.
अक्षरी रक्कम [AmountInWords.cs](Services/AmountInWords.cs) — भारतीय **लाख / कोटी** पद्धत, नेहमी English मध्ये (पावतीची प्रथा).

---

## 7. Role-Based Access (Access Control) 🔒

Hierarchy मध्ये तीन roles:
- **Admin** — सगळे controllers `[Authorize(Roles = "Admin")]`
- **Staff** — `StaffPortalController` (`[Authorize(Roles = "Staff")]`) — पैसा data नाही
- **Tenant** — `TenantPortalController` (`[Authorize(Roles = "Tenant")]`) — फक्त स्वतःची माहिती (Flat 101)

Login redirect `AccountController.Login` मध्ये role नुसार होतो. Unauthorized → `/Account/AccessDenied`.

---

## 8. NuGet Packages 📦

| Package | Version | Use |
|---|---|---|
| `Microsoft.EntityFrameworkCore.Sqlite` | 8.0.* | SQLite DB |
| `Microsoft.EntityFrameworkCore.Design` | 8.0.* | Design-time tools |
| `Microsoft.AspNetCore.Identity.EntityFrameworkCore` | 8.0.* | Identity + EF |
| `Microsoft.AspNetCore.Identity.UI` | 8.0.* | Identity defaults |

---

## 9. Demo Data / Seeding 🌱

`DbSeeder.cs` start होताना (पहिल्यांदा) auto टाकते:
- 3 Users (Admin/Staff/Tenant) + Roles
- 8 Flats (6 occupied, 2 vacant) — Indian किरायेदार
- 4 Staff + monthly SalarySheets
- Water tankers + Municipal bills (**current month**)
- 4 Complaints, Expenses, RentPayments (current month), ParkingSlots, Visitors, Vendors, Notices

> सगळा डेटा **current month** साठी तयार होतो — demo नेहमी live राहतो.

---

## 10. Troubleshooting 🛠

| Problem | Solution |
|---|---|
| Login → `404 /Identity/Account/Login` | आधीचा bug होता — आता `Account/Login` वापरते (फिक्स झालेले) |
| Port बिझी | दुसरा port: `dotnet run --urls http://localhost:5087` |
| Warning "Failed to determine https port" | Dev मध्ये https redirect skip (ही आता edge case) |
| DB जुना डेटा | `buildingmanagement.db*` files delete करा → पुन्हा seed होईल |
| Exe locked (MSB3027 on build) | App चालू आहे → `Stop-Process` करा किंवा `Ctrl+C` करून rebuild करा |
| Marathi text नीट नाही दिसत | Font: Noto Sans Devanagari (CDN) — internet हवं; पण.css `googlefonts` import करतं |

---

## 11. Deploy (Production / VPS) 🚢

> ✅ **Ready scripts:** [`deploy/`](deploy/) folder — पूर्ण step-by-step guide [`deploy/DEPLOY.md`](deploy/DEPLOY.md). एका command मध्ये setup: `sudo bash deploy/setup-server.sh yourdomain.com owner@email`

### Production मध्ये app आपोआप काय वेगळं करते

`ASPNETCORE_ENVIRONMENT=Production` असल्यावर:

| गोष्ट | वर्तन |
|---|---|
| **Demo data** | तयार होत नाही — कोरी DB. Flats / Staff / tenants तुम्ही स्वतः टाका |
| **Demo passwords** | `Admin@123`, `Tenant@101` … एकही तयार होत नाही |
| **पहिला Admin** | `Seed:AdminPassword` दिला नसेल तर **random strong password** तयार होतो व log मध्ये एकदाच छापला जातो |
| **Auth keys** | `keys/` folder मध्ये persist — restart / deploy नंतरही users logged-in राहतात |
| **Reverse proxy** | `X-Forwarded-Proto` / `X-Forwarded-For` ओळखले जातात — Nginx मागे https बरोबर चालतं |
| **DB path** | relative असला तरी content root पासून absolute होतो — systemd चा working dir बदलला तरी DB हरवत नाही |

### ⚙️ Configuration keys

| Key | Env var | डीफॉल्ट | काम |
|---|---|---|---|
| `ConnectionStrings:DefaultConnection` | `ConnectionStrings__DefaultConnection` | `Data Source=buildingmanagement.db` | SQLite file |
| `Seed:DemoData` | `Seed__DemoData` | Dev `true`, Prod `false` | डेमो डेटा |
| `Seed:AdminEmail` | `Seed__AdminEmail` | `admin@building.com` | पहिला Admin |
| `Seed:AdminPassword` | `Seed__AdminPassword` | (random → log मध्ये) | त्याचा password |
| `DataProtection:KeyPath` | `DataProtection__KeyPath` | `<app>/keys` | Auth key folder |

### 🚀 VPS steps (Ubuntu 22.04 + Nginx)

**1. Publish (तुमच्या PC वर):**
```bash
dotnet publish -c Release -o ./publish
```

**2. VPS वर runtime + nginx:**
```bash
sudo apt update && sudo apt install -y aspnetcore-runtime-8.0 nginx
```

**3. Files copy:**
```bash
scp -r ./publish/* root@YOUR_VPS_IP:/var/www/building/
```

**4. systemd service** — `/etc/systemd/system/building.service`:
```ini
[Unit]
Description=Building Management
[Service]
WorkingDirectory=/var/www/building
ExecStart=/usr/bin/dotnet /var/www/building/BuildingManagement.dll
Restart=always
User=www-data
Environment=ASPNETCORE_ENVIRONMENT=Production
Environment=ASPNETCORE_URLS=http://127.0.0.1:5000
Environment=Seed__AdminEmail=owner@yourbuilding.com
Environment=Seed__AdminPassword=<एक मजबूत password>
[Install]
WantedBy=multi-user.target
```
```bash
sudo chown -R www-data:www-data /var/www/building && sudo systemctl enable --now building
```

> `Seed__AdminPassword` न दिल्यास generated password इथे मिळेल:
> `sudo journalctl -u building | grep "First Admin login"`

**5. Nginx reverse proxy** — `/etc/nginx/sites-available/building`:
```nginx
server {
    listen 80;
    server_name yourdomain.com;
    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```
```bash
sudo ln -s /etc/nginx/sites-available/building /etc/nginx/sites-enabled/ && sudo nginx -t && sudo systemctl reload nginx
```

**6. Free SSL:**
```bash
sudo apt install -y certbot python3-certbot-nginx && sudo certbot --nginx -d yourdomain.com
```

**7. DB backup (रोज रात्री 2 वाजता):**
```bash
sudo mkdir -p /root/backup && echo '0 2 * * * cp /var/www/building/buildingmanagement.db /root/backup/bm-$(date +\%F).db' | sudo crontab -
```

> ⚠️ `keys/` folder कधीही delete करू नका आणि git मध्ये push करू नका — तो machine secret आहे. Delete केला तर सगळे logged-in users बाहेर पडतील.

---

*© 2025 Sadguru Building Management — Developed by Microkernel IT Services*