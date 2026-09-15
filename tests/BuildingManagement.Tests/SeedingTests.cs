using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace BuildingManagement.Tests;

/// <summary>
/// Seeding is what a fresh production database starts with. The demo flats and the
/// well-known demo logins (admin@building.com / Admin@123, tenant101 …) must never
/// reach a real building — but the deployment still has to be reachable, so exactly
/// one Admin is always created.
/// </summary>
public class SeedingTests
{
    [Fact]
    public async Task Production_seeding_creates_only_the_roles_and_one_Admin()
    {
        using var db = TestDatabase.CreateMigrated();
        using var services = TestIdentity.Build(db.Context);

        await DbSeeder.SeedAsync(services, new SeedOptions { IncludeDemoData = false });

        var users = services.GetRequiredService<UserManager<ApplicationUser>>();
        var roles = services.GetRequiredService<RoleManager<IdentityRole>>();

        Assert.True(await roles.RoleExistsAsync("Admin"));
        Assert.True(await roles.RoleExistsAsync("Staff"));
        Assert.True(await roles.RoleExistsAsync("Tenant"));

        Assert.Single(users.Users.ToList());
        Assert.Single(await users.GetUsersInRoleAsync("Admin"));

        Assert.Empty(await db.Context.Flats.ToListAsync());
        Assert.Empty(await db.Context.Staff.ToListAsync());
        Assert.Empty(await db.Context.Expenses.ToListAsync());
        Assert.Empty(await db.Context.Notices.ToListAsync());
    }

    [Fact]
    public async Task Production_seeding_never_uses_the_demo_admin_password()
    {
        using var db = TestDatabase.CreateMigrated();
        using var services = TestIdentity.Build(db.Context);

        await DbSeeder.SeedAsync(services, new SeedOptions { IncludeDemoData = false });

        var users = services.GetRequiredService<UserManager<ApplicationUser>>();
        var admin = await users.FindByEmailAsync(SeedOptions.DefaultAdminEmail);

        Assert.NotNull(admin);
        Assert.False(await users.CheckPasswordAsync(admin!, "Admin@123"));
    }

    [Fact]
    public async Task A_configured_admin_email_and_password_are_used_as_given()
    {
        using var db = TestDatabase.CreateMigrated();
        using var services = TestIdentity.Build(db.Context);

        await DbSeeder.SeedAsync(services, new SeedOptions
        {
            IncludeDemoData = false,
            AdminEmail = "owner@sadguru.in",
            AdminPassword = "Sadguru@2026"
        });

        var users = services.GetRequiredService<UserManager<ApplicationUser>>();
        var admin = await users.FindByEmailAsync("owner@sadguru.in");

        Assert.NotNull(admin);
        Assert.True(await users.CheckPasswordAsync(admin!, "Sadguru@2026"));
        Assert.Contains("Admin", await users.GetRolesAsync(admin!));
        Assert.Equal("owner@sadguru.in", admin!.UserName);
    }

    [Fact]
    public async Task Seeding_again_keeps_the_password_the_operator_changed_to()
    {
        using var db = TestDatabase.CreateMigrated();
        using var services = TestIdentity.Build(db.Context);
        var users = services.GetRequiredService<UserManager<ApplicationUser>>();

        await DbSeeder.SeedAsync(services, new SeedOptions
        {
            IncludeDemoData = false,
            AdminPassword = "FirstRun@123"
        });

        var admin = await users.FindByEmailAsync(SeedOptions.DefaultAdminEmail);
        await users.RemovePasswordAsync(admin!);
        await users.AddPasswordAsync(admin!, "Changed@456");

        // A restart runs the seeder again.
        await DbSeeder.SeedAsync(services, new SeedOptions
        {
            IncludeDemoData = false,
            AdminPassword = "FirstRun@123"
        });

        var reloaded = await users.FindByEmailAsync(SeedOptions.DefaultAdminEmail);
        Assert.True(await users.CheckPasswordAsync(reloaded!, "Changed@456"));
        Assert.Single(await users.GetUsersInRoleAsync("Admin"));
    }

    [Fact]
    public async Task Demo_seeding_still_fills_the_building_for_development()
    {
        using var db = TestDatabase.CreateMigrated();
        using var services = TestIdentity.Build(db.Context);

        await DbSeeder.SeedAsync(services, new SeedOptions { IncludeDemoData = true });

        var users = services.GetRequiredService<UserManager<ApplicationUser>>();

        var admin = await users.FindByEmailAsync(SeedOptions.DefaultAdminEmail);
        Assert.True(await users.CheckPasswordAsync(admin!, "Admin@123"));

        var tenant = await users.FindByEmailAsync("tenant101@building.com");
        Assert.NotNull(tenant);
        Assert.Equal("101", tenant!.FlatNumber);
        Assert.Contains("Tenant", await users.GetRolesAsync(tenant));

        Assert.Equal(8, await db.Context.Flats.CountAsync());
        Assert.Equal(4, await db.Context.Staff.CountAsync());
        Assert.NotEmpty(await db.Context.Notices.ToListAsync());
        Assert.NotEmpty(await db.Context.RentPayments.ToListAsync());
    }

    [Fact]
    public async Task An_Admin_that_lost_its_role_gets_it_back_instead_of_a_duplicate()
    {
        using var db = TestDatabase.CreateMigrated();
        using var services = TestIdentity.Build(db.Context);
        var users = services.GetRequiredService<UserManager<ApplicationUser>>();

        await DbSeeder.SeedAsync(services, new SeedOptions { IncludeDemoData = false });

        var admin = await users.FindByEmailAsync(SeedOptions.DefaultAdminEmail);
        await users.RemoveFromRoleAsync(admin!, "Admin");

        await DbSeeder.SeedAsync(services, new SeedOptions { IncludeDemoData = false });

        Assert.Single(users.Users.ToList());
        Assert.Contains("Admin", await users.GetRolesAsync((await users.FindByEmailAsync(SeedOptions.DefaultAdminEmail))!));
    }
}
