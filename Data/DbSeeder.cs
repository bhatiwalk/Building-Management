using System.Security.Cryptography;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace BuildingManagement.Data;

public static class DbSeeder
{
    public static async Task SeedAsync(IServiceProvider services, SeedOptions options)
    {
        var context = services.GetRequiredService<ApplicationDbContext>();
        var userManager = services.GetRequiredService<UserManager<ApplicationUser>>();
        var roleManager = services.GetRequiredService<RoleManager<IdentityRole>>();
        var logger = services.GetRequiredService<ILoggerFactory>().CreateLogger(typeof(DbSeeder));

        // Demo data uses the CURRENT month so the dashboard always looks alive
        var now = DateTime.Today;
        var month = new DateTime(now.Year, now.Month, 1);

        // ---- Roles + the first Admin: always, in every environment ----
        foreach (var role in new[] { "Admin", "Staff", "Tenant" })
        {
            if (!await roleManager.RoleExistsAsync(role))
            {
                await roleManager.CreateAsync(new IdentityRole(role));
            }
        }

        await EnsureFirstAdminAsync(userManager, options, logger);

        // Everything below is demo content. A production database stays empty
        // until the Admin adds the real flats, staff and logins.
        if (!options.IncludeDemoData)
        {
            return;
        }

        // Demo Staff user (can see Complaints / Visitors / Notices only)
        if (await userManager.FindByEmailAsync("staff@building.com") == null)
        {
            var staffUser = new ApplicationUser
            {
                UserName = "staff",
                Email = "staff@building.com",
                FullName = "रमेश कांबळे",
                StaffRole = "Watchman"
            };
            var result = await userManager.CreateAsync(staffUser, "Staff@123");
            if (result.Succeeded)
            {
                await userManager.AddToRoleAsync(staffUser, "Staff");
            }
        }

        // ---- Seed Tenant users (per flat) ----
        // Each occupied flat gets its own login: tenant{flat}@building.com / Tenant@{flat}
        // TenantPortalController filters by user.FlatNumber — so each tenant only sees their own data
        var tenantAccounts = new[]
        {
            new { Email = "tenant101@building.com", Password = "Tenant@101", Name = "राहुल शर्मा", Flat = "101" },
            new { Email = "tenant102@building.com", Password = "Tenant@102", Name = "प्रिया देशमुख", Flat = "102" },
            new { Email = "tenant201@building.com", Password = "Tenant@201", Name = "अमित पाटील", Flat = "201" },
            new { Email = "tenant202@building.com", Password = "Tenant@202", Name = "सुनील जाधव", Flat = "202" },
            new { Email = "tenant301@building.com", Password = "Tenant@301", Name = "नेहा कुलकर्णी", Flat = "301" },
            new { Email = "tenant302@building.com", Password = "Tenant@302", Name = "विकास मोरे", Flat = "302" }
        };
        foreach (var t in tenantAccounts)
        {
            if (await userManager.FindByEmailAsync(t.Email) == null)
            {
                var user = new ApplicationUser
                {
                    UserName = t.Email,
                    Email = t.Email,
                    FullName = t.Name,
                    FlatNumber = t.Flat
                };
                var result = await userManager.CreateAsync(user, t.Password);
                if (result.Succeeded)
                {
                    await userManager.AddToRoleAsync(user, "Tenant");
                }
            }
        }

        // ---- Seed Flats ----
        if (!await context.Flats.AnyAsync())
        {
            context.Flats.AddRange(
                new Flat { FlatNumber = "101", FlatType = "1 BHK", TenantName = "राहुल शर्मा", Phone = "9876543210", AadharNumber = "1234-5678-9012", MonthlyRent = 12000, SecurityDeposit = 24000, CheckInDate = now.AddMonths(-24), LeaseEndDate = now.AddMonths(12), Status = FlatStatus.Active },
                new Flat { FlatNumber = "102", FlatType = "1 BHK", TenantName = "प्रिया देशमुख", Phone = "9765432109", AadharNumber = "2234-5678-9012", MonthlyRent = 10500, SecurityDeposit = 21000, CheckInDate = now.AddMonths(-22), LeaseEndDate = now.AddMonths(14), Status = FlatStatus.Active },
                new Flat { FlatNumber = "201", FlatType = "2 BHK", TenantName = "अमित पाटील", Phone = "9654321098", AadharNumber = "3234-5678-9012", MonthlyRent = 13000, SecurityDeposit = 26000, CheckInDate = now.AddMonths(-30), LeaseEndDate = now.AddMonths(3), Status = FlatStatus.Pending },
                new Flat { FlatNumber = "202", FlatType = "2 BHK", TenantName = "सुनील जाधव", Phone = "9111222333", AadharNumber = "4234-5678-9012", MonthlyRent = 11000, SecurityDeposit = 22000, CheckInDate = now.AddMonths(-30), LeaseEndDate = now.AddMonths(6), Status = FlatStatus.Active },
                new Flat { FlatNumber = "301", FlatType = "3 BHK", TenantName = "नेहा कुलकर्णी", Phone = "9543210987", AadharNumber = "5234-5678-9012", MonthlyRent = 14500, SecurityDeposit = 29000, CheckInDate = now.AddMonths(-26), LeaseEndDate = now.AddMonths(12), Status = FlatStatus.Active },
                new Flat { FlatNumber = "302", FlatType = "3 BHK", TenantName = "विकास मोरे", Phone = "9444555666", AadharNumber = "6234-5678-9012", MonthlyRent = 13500, SecurityDeposit = 27000, CheckInDate = now.AddMonths(-24), LeaseEndDate = now.AddMonths(14), Status = FlatStatus.Active },
                new Flat { FlatNumber = "401", FlatType = "2 BHK", MonthlyRent = 12000, Status = FlatStatus.Vacant },
                new Flat { FlatNumber = "402", FlatType = "2 BHK", MonthlyRent = 12000, Status = FlatStatus.Vacant }
            );
            await context.SaveChangesAsync();
        }

        // ---- Seed Staff + Salary ----
        if (!await context.Staff.AnyAsync())
        {
            context.Staff.AddRange(
                new Staff { Name = "रमेश कांबळे", Role = "Watchman", Phone = "9111222333", MonthlySalary = 8500, EmploymentType = EmploymentType.FullTime, JoinDate = now.AddMonths(-40) },
                new Staff { Name = "सुरेश मोरे", Role = "Sweeper", Phone = "9222333444", MonthlySalary = 6000, EmploymentType = EmploymentType.FullTime, JoinDate = now.AddMonths(-38) },
                new Staff { Name = "गीता बोरकर", Role = "Lift Operator", Phone = "9333444555", MonthlySalary = 7200, EmploymentType = EmploymentType.FullTime, JoinDate = now.AddMonths(-34) },
                new Staff { Name = "विनोद साळवे", Role = "Plumber", Phone = "9444555666", MonthlySalary = 9000, EmploymentType = EmploymentType.PartTime, JoinDate = now.AddMonths(-42) }
            );
            await context.SaveChangesAsync();

            var staff = await context.Staff.ToListAsync();
            context.SalarySheets.AddRange(
                new SalarySheet { StaffId = staff[0].Id, Month = month, BasicSalary = 8500, NetPay = 8500, DatePaid = month.AddDays(1), Status = PaymentStatus.Paid },
                new SalarySheet { StaffId = staff[1].Id, Month = month, BasicSalary = 6000, Deductions = 500, NetPay = 5500, Status = PaymentStatus.Pending, Notes = "leave" },
                new SalarySheet { StaffId = staff[2].Id, Month = month, BasicSalary = 7200, NetPay = 7200, DatePaid = month.AddDays(2), Status = PaymentStatus.Paid },
                new SalarySheet { StaffId = staff[3].Id, Month = month, BasicSalary = 9000, NetPay = 9000, Status = PaymentStatus.Pending }
            );
            await context.SaveChangesAsync();
        }

        // ---- Seed Water ----
        if (!await context.WaterTankers.AnyAsync())
        {
            context.WaterTankers.AddRange(
                new WaterTanker { Date = month.AddDays(17), SupplierName = "Shri Tanker Service", DriverName = "रमेश", TankerSize = 6000, Amount = 550, PaymentStatus = PaymentStatus.Paid },
                new WaterTanker { Date = month.AddDays(13), SupplierName = "Shri Tanker Service", DriverName = "सुनील", TankerSize = 6000, Amount = 550, PaymentStatus = PaymentStatus.Paid },
                new WaterTanker { Date = month.AddDays(9), SupplierName = "Jay Tanker", DriverName = "अनिल", TankerSize = 4000, Amount = 400, PaymentStatus = PaymentStatus.Pending },
                new WaterTanker { Date = month.AddDays(4), SupplierName = "Shri Tanker Service", DriverName = "रमेश", TankerSize = 6000, Amount = 550, PaymentStatus = PaymentStatus.Paid }
            );
            context.MunicipalWaterBills.AddRange(
                new MunicipalWaterBill { Month = month, Units = 340, Amount = 2400, DueDate = month.AddDays(28), Status = PaymentStatus.Pending },
                new MunicipalWaterBill { Month = month.AddMonths(-1), Units = 310, Amount = 2170, DueDate = month.AddMonths(-1).AddDays(28), Status = PaymentStatus.Paid },
                new MunicipalWaterBill { Month = month.AddMonths(-2), Units = 290, Amount = 2030, DueDate = month.AddMonths(-2).AddDays(28), Status = PaymentStatus.Paid },
                new MunicipalWaterBill { Month = month.AddMonths(-3), Units = 320, Amount = 2240, DueDate = month.AddMonths(-3).AddDays(28), Status = PaymentStatus.Paid }
            );
            await context.SaveChangesAsync();
        }

        // ---- Seed Complaints ----
        if (!await context.Complaints.AnyAsync())
        {
            context.Complaints.AddRange(
                new Complaint { FlatNumber = "202", TenantName = "सुनील जाधव", Category = "Plumbing", Priority = ComplaintPriority.High, Description = "बाथरूम मध्ये पाणी गळत आहे, खाली flat मध्ये जाते. तातडीने दुरुस्ती हवी.", Status = ComplaintStatus.Open, CreatedAt = month.AddDays(19) },
                new Complaint { FlatNumber = "सर्व floors", TenantName = "नेहा कुलकर्णी", Category = "Lift", Priority = ComplaintPriority.High, Description = "Lift काम करत नाही. Mechanic बोलवला आहे.", Status = ComplaintStatus.InProgress, CreatedAt = month.AddDays(17), AssignedTo = "गीता बोरकर" },
                new Complaint { FlatNumber = "B Wing", TenantName = "राहुल शर्मा", Category = "Parking", Priority = ComplaintPriority.Medium, Description = "दुसऱ्याने माझ्या allocated parking spot मध्ये गाडी लावली.", Status = ComplaintStatus.Open, CreatedAt = month.AddDays(14) },
                new Complaint { FlatNumber = "Entrance", TenantName = "प्रिया देशमुख", Category = "Other", Priority = ComplaintPriority.Low, Description = "Entrance ला light नव्हती. नवीन bulb बदलली.", Status = ComplaintStatus.Closed, CreatedAt = month.AddDays(10), ResolvedAt = month.AddDays(12) }
            );
            await context.SaveChangesAsync();
        }

        // ---- Seed Expenses ----
        if (!await context.Expenses.AnyAsync())
        {
            context.Expenses.AddRange(
                new Expense { Date = month.AddDays(17), Category = ExpenseCategory.Water, Description = "Tanker — 6000L (Shri Tanker)", Amount = 550, HasBill = true },
                new Expense { Date = month.AddDays(15), Category = ExpenseCategory.Maintenance, Description = "Lift motor repair", Amount = 3200, HasBill = true },
                new Expense { Date = month.AddDays(14), Category = ExpenseCategory.Electricity, Description = "Common area light bill", Amount = 1850, HasBill = true },
                new Expense { Date = month.AddDays(13), Category = ExpenseCategory.Water, Description = "Tanker — 6000L (Shri Tanker)", Amount = 550, HasBill = true },
                new Expense { Date = month.AddDays(9), Category = ExpenseCategory.Cleaning, Description = "Monthly cleaning contract", Amount = 2000, HasBill = false },
                new Expense { Date = month.AddDays(9), Category = ExpenseCategory.Water, Description = "Tanker — 4000L (Jay Tanker)", Amount = 400, HasBill = false },
                new Expense { Date = month.AddDays(4), Category = ExpenseCategory.Water, Description = "Tanker — 6000L (Shri Tanker)", Amount = 550, HasBill = true },
                new Expense { Date = month.AddDays(0), Category = ExpenseCategory.Other, Description = "Gardening tools", Amount = 300, HasBill = false }
            );
            await context.SaveChangesAsync();
        }

        // ---- Seed Notices ----
        if (!await context.Notices.AnyAsync())
        {
            context.Notices.AddRange(
                new Notice { Title = "पाणी टंचाई", Content = "पुढील आठवड्यात Municipal पाणी पुरवठा बंद राहणार आहे. कृपया पाणी साठवा.", PostedAt = month.AddDays(24), IsPinned = true },
                new Notice { Title = "इमारत देखभाल", Content = "या महिन्यात इमारतीची साफसफाई व पेंटिंग होणार आहे.", PostedAt = month.AddDays(19) },
                new Notice { Title = "सभा", Content = "मासिक सोसायटी सभा या महिन्याच्या शेवटी सायं. 6 वाजता होणार आहे.", PostedAt = month.AddDays(17) }
            );
            await context.SaveChangesAsync();
        }

        // ---- Seed Rent Payments (current month) ----
        if (!await context.RentPayments.AnyAsync())
        {
            var flats = await context.Flats.ToListAsync();
            foreach (var flat in flats.Where(f => f.Status == FlatStatus.Active))
            {
                context.RentPayments.Add(new RentPayment
                {
                    FlatId = flat.Id,
                    Month = month,
                    Amount = flat.MonthlyRent,
                    PaidDate = month.AddDays(flat.FlatNumber == "202" ? 18 : 1),
                    PaymentMethod = flat.FlatNumber == "202" ? "UPI" : "Cash",
                    TxnId = $"RCT-{month:MMM}-{flat.FlatNumber}",
                    Status = RentStatus.Paid
                });
            }
            foreach (var flat in flats.Where(f => f.Status == FlatStatus.Pending))
            {
                context.RentPayments.Add(new RentPayment
                {
                    FlatId = flat.Id,
                    Month = month,
                    Amount = flat.MonthlyRent,
                    Status = RentStatus.Overdue
                });
            }
            await context.SaveChangesAsync();
        }

        // ---- Seed Parking ----
        if (!await context.ParkingSlots.AnyAsync())
        {
            context.ParkingSlots.AddRange(
                new ParkingSlot { SlotNumber = "A1", Location = "B1", VehicleNumber = "MH12AB1234", OwnerName = "राहुल शर्मा", FlatNumber = "101", AllocatedDate = now.AddMonths(-20), MonthlyCharge = 500, IsOccupied = true },
                new ParkingSlot { SlotNumber = "A2", Location = "B1", VehicleNumber = "MH12CD5678", OwnerName = "प्रिया देशमुख", FlatNumber = "102", AllocatedDate = now.AddMonths(-18), MonthlyCharge = 500, IsOccupied = true },
                new ParkingSlot { SlotNumber = "A3", Location = "B1", VehicleNumber = "", OwnerName = "", FlatNumber = "", MonthlyCharge = 500, IsOccupied = false },
                new ParkingSlot { SlotNumber = "A4", Location = "B1", VehicleNumber = "MH12EF9012", OwnerName = "अमित पाटील", FlatNumber = "201", AllocatedDate = now.AddMonths(-25), MonthlyCharge = 500, IsOccupied = true },
                new ParkingSlot { SlotNumber = "B1", Location = "B2", VehicleNumber = "", OwnerName = "", FlatNumber = "", MonthlyCharge = 500, IsOccupied = false },
                new ParkingSlot { SlotNumber = "B2", Location = "B2", VehicleNumber = "MH12GH3456", OwnerName = "नेहा कुलकर्णी", FlatNumber = "301", AllocatedDate = now.AddMonths(-20), MonthlyCharge = 500, IsOccupied = true }
            );
            await context.SaveChangesAsync();
        }

        // ---- Seed Visitors ----
        if (!await context.Visitors.AnyAsync())
        {
            context.Visitors.AddRange(
                new Visitor { Name = "अजय साळवे", Phone = "9876511111", VehicleNumber = "MH12XY7890", FlatNumber = "101", Purpose = "नातेवाईक भेट", CheckIn = month.AddDays(19).AddHours(10).AddMinutes(30), CheckOut = month.AddDays(19).AddHours(14), StaffName = "रमेश कांबळे", IsInside = false },
                new Visitor { Name = "कौशल electrician", Phone = "9876522222", FlatNumber = "202", Purpose = "Light दुरुस्ती", CheckIn = month.AddDays(20).AddHours(9), StaffName = "रमेश कांबळे", IsInside = true },
                new Visitor { Name = "स्विगी डिलिव्हरी", Phone = "9876533333", FlatNumber = "201", Purpose = "Food Delivery", CheckIn = month.AddDays(20).AddHours(19).AddMinutes(45), CheckOut = month.AddDays(20).AddHours(19).AddMinutes(50), StaffName = "सुरेश मोरे", IsInside = false }
            );
            await context.SaveChangesAsync();
        }

        // ---- Seed Vendors ----
        if (!await context.Vendors.AnyAsync())
        {
            context.Vendors.AddRange(
                new Vendor { Name = "Shri Tanker Service", Category = "Water", Phone = "9876540001", ContractStart = month.AddMonths(-6), ContractEnd = month.AddMonths(6), ContractAmount = 2400, Description = "साप्ताहिक पाणी टँकर", IsActive = true },
                new Vendor { Name = "CleanMasters", Category = "Cleaning", Phone = "9876540002", ContractStart = month.AddMonths(-6), ContractEnd = month.AddMonths(6), ContractAmount = 2000, Description = "मासिक स्वच्छता करार", IsActive = true },
                new Vendor { Name = "LiftMart", Category = "Lift", Phone = "9876540003", ContractStart = month.AddMonths(-4), ContractEnd = month.AddMonths(2), ContractAmount = 5000, Description = "लिफ्ट AMC", IsActive = true }
            );
            await context.SaveChangesAsync();
        }
    }

    /// <summary>
    /// Creates the very first Admin login when the database has none. Never touches
    /// an existing Admin, so an operator who changed the password keeps it.
    /// </summary>
    private static async Task EnsureFirstAdminAsync(
        UserManager<ApplicationUser> userManager, SeedOptions options, ILogger logger)
    {
        if ((await userManager.GetUsersInRoleAsync("Admin")).Count > 0)
        {
            return;
        }

        var existing = await userManager.FindByEmailAsync(options.AdminEmail);
        if (existing != null)
        {
            // The account is there but lost its role (hand-edited database).
            await userManager.AddToRoleAsync(existing, "Admin");
            logger.LogWarning("Restored the Admin role on the existing account {Email}.", options.AdminEmail);
            return;
        }

        var generated = false;
        var password = options.AdminPassword;
        if (string.IsNullOrWhiteSpace(password))
        {
            if (options.IncludeDemoData)
            {
                password = "Admin@123";
            }
            else
            {
                password = GeneratePassword();
                generated = true;
            }
        }

        var admin = new ApplicationUser
        {
            UserName = options.AdminEmail,
            Email = options.AdminEmail,
            EmailConfirmed = true,
            FullName = "Building Admin"
        };

        var result = await userManager.CreateAsync(admin, password);
        if (!result.Succeeded)
        {
            logger.LogError("Could not create the first Admin login: {Errors}",
                string.Join(" ", result.Errors.Select(e => e.Description)));
            return;
        }

        await userManager.AddToRoleAsync(admin, "Admin");

        if (generated)
        {
            logger.LogWarning(
                "First Admin login created: {Email} / {Password} — printed once, change it now. " +
                "Set Seed:AdminPassword (or ConnectionStrings-style env var Seed__AdminPassword) to choose it yourself.",
                options.AdminEmail, password);
        }
    }

    /// <summary>A random password that always satisfies the configured Identity rules.</summary>
    private static string GeneratePassword()
    {
        const string lower = "abcdefghijkmnopqrstuvwxyz";
        const string upper = "ABCDEFGHJKLMNPQRSTUVWXYZ";
        const string digits = "23456789";
        const string symbols = "@#$%*?";

        var characters = new List<char>
        {
            Pick(lower), Pick(upper), Pick(digits), Pick(symbols)
        };

        var pool = lower + upper + digits + symbols;
        while (characters.Count < 16)
        {
            characters.Add(Pick(pool));
        }

        // Shuffle so the guaranteed characters are not always in the same slots.
        for (var i = characters.Count - 1; i > 0; i--)
        {
            var j = RandomNumberGenerator.GetInt32(i + 1);
            (characters[i], characters[j]) = (characters[j], characters[i]);
        }

        return new string(characters.ToArray());

        static char Pick(string set) => set[RandomNumberGenerator.GetInt32(set.Length)];
    }
}
