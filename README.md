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
| **DB create method** | `context.Database.EnsureCreated()` (startup वर, Program.cs) |
| **Seeding** | `DbSeeder.cs` — start होताना demo data auto टाकते (फक्त पहिल्यांदा) |
| **Migrations** | वापरलेला नाही एखाद्या; `EnsureCreated` डेमो साठी simple. |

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
| `Expenses` | खर्च (category-wise) |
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

> Demo passwords are **not secure** — Production मध्ये बदला / हटवा.
> Pattern: `tenant{flat}@building.com` / `Tenant@{flat}` — प्रत्येक tenant फक्त स्वतःचं flat पाहू शकतो.

---

## 5. Modules / Features 📦

| Module | Controller | URL Path | Role |
|---|---|---|---|
| **Login / Logout** | AccountController | `/Account/Login` | All |
| **Dashboard** | DashboardController | `/Dashboard` | 👑 Admin |
| **Flats** | FlatsController | `/Flats` | 👑 Admin |
| **Rent Collection** | RentController | `/Rent` | 👑 Admin |
| **Staff** | StaffController | `/Staff` | 👑 Admin |
| **Salary Sheets** | SalariesController | `/Salaries` | 👑 Admin |
| **Water** | WaterController | `/Water` | 👑 Admin |
| **Complaints** | ComplaintsController | `/Complaints` | 👑 Admin |
| **Expenses** | ExpensesController | `/Expenses` | 👑 Admin |
| **Parking** | ParkingController | `/Parking` | 👑 Admin |
| **Visitors** | VisitorsController | `/Visitors` | 👑 Admin |
| **Vendors** | VendorsController | `/Vendors` | 👑 Admin |
| **Notice Board** | NoticesController | `/Notices` | 👑 Admin |
| **Monthly Report** | ReportsController | `/Reports` | 👑 Admin |
| **Staff Portal** | StaffPortalController | `/StaffPortal` | 🛠 Staff |
| **Tenant Portal** | TenantPortalController | `/TenantPortal` | 🏠 Tenant |

---

## 6. Project Structure 🗂

```
D:\Building Management\BuildingManagement\
├── Program.cs                     # Startup + DI + Identity + DB config
├── BuildingManagement.csproj      # Packages
├── appsettings.json               # Settings (logging)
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
│   ├── StaffPortalController.cs   # Staff role
│   ├── TenantPortalController.cs  # Tenant role
│   └── HomeController.cs          # Role-based redirect
├── Data\
│   ├── ApplicationDbContext.cs    # DbContext + tables
│   └── DbSeeder.cs                # Demo data seeding
├── Models\
│   ├── ApplicationUser.cs         # Identity user (+FlatNumber, StaffRole)
│   ├── Flat.cs / Staff.cs / Water.cs
│   ├── Complaint.cs (Expense) / SalarySheet.cs / Operations.cs
│   ├── Enums.cs
│   └── ViewModels\                # DashboardViewModel etc.
├── Views\                         # All Razor views (Marathi UI)
├── wwwroot\
│   ├── css\site.css               # Custom theme (sidebar layout)
│   ├── js\site.js
│   └── lib\bootstrap + jquery     # Local frontend libs
└── Properties\launchSettings.json # Ports / profiles
```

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

## 11. Deploy (Production) 🚢

- **Simple:** Railway / Render — `dotnet publish` करून file upload
- **Proper:** Azure App Service — SQLite → SQL Server/LocalDB बदलायचा असेल तर connection string बदला
- **Publish command:**
  ```
  dotnet publish -c Release -o ./publish
  ```
- **Important:** Production मध्ये demo passwords हटवा + `ASPNETCORE_ENVIRONMENT=Production` सेट करा (https redirect auto सुरू होईल).

---

*© 2025 Sadguru Building Management — Developed by Microkernel IT Services*