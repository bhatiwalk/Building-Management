using System.Security.Claims;
using BuildingManagement.Controllers;
using BuildingManagement.Data;
using BuildingManagement.Models;
using BuildingManagement.Models.ViewModels;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.ViewFeatures;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace BuildingManagement.Tests;

/// <summary>
/// Users &amp; Access — the Admin-facing screen that hands a new tenant or staff
/// member their login, changes their role, resets a password, or blocks them.
/// Uses the real Identity stack over the migrated SQLite test database.
/// </summary>
public class UserManagementTests
{
    [Fact]
    public async Task Creating_a_tenant_login_links_it_to_the_flat_and_the_Tenant_role()
    {
        using var harness = await IdentityHarness.CreateAsync();

        var result = await harness.Controller.Create(new CreateUserViewModel
        {
            Email = "tenant401@building.com",
            FullName = "Sunita Rane",
            Phone = "9876500001",
            Role = "Tenant",
            FlatNumber = "401",
            Password = "Tenant@401",
            ConfirmPassword = "Tenant@401"
        });

        AssertRedirectsToIndex(result);

        var user = await harness.Users.FindByEmailAsync("tenant401@building.com");
        Assert.NotNull(user);
        Assert.Equal("401", user!.FlatNumber);
        Assert.Null(user.StaffRole);
        Assert.Equal("tenant401@building.com", user.UserName);
        Assert.Contains("Tenant", await harness.Users.GetRolesAsync(user));
        Assert.True(await harness.Users.CheckPasswordAsync(user, "Tenant@401"));
    }

    [Fact]
    public async Task Creating_a_staff_login_stores_the_staff_role_and_no_flat()
    {
        using var harness = await IdentityHarness.CreateAsync();

        await harness.Controller.Create(new CreateUserViewModel
        {
            Email = "watchman@building.com",
            FullName = "Ganesh Pawar",
            Role = "Staff",
            StaffRole = "Watchman",
            FlatNumber = "401", // ignored for a Staff login
            Password = "Staff@123",
            ConfirmPassword = "Staff@123"
        });

        var user = await harness.Users.FindByEmailAsync("watchman@building.com");
        Assert.NotNull(user);
        Assert.Equal("Watchman", user!.StaffRole);
        Assert.Null(user.FlatNumber);
        Assert.Contains("Staff", await harness.Users.GetRolesAsync(user));
    }

    [Fact]
    public async Task A_tenant_login_without_a_flat_is_rejected()
    {
        using var harness = await IdentityHarness.CreateAsync();

        var result = await harness.Controller.Create(new CreateUserViewModel
        {
            Email = "nobody@building.com",
            Role = "Tenant",
            FlatNumber = null,
            Password = "Tenant@123",
            ConfirmPassword = "Tenant@123"
        });

        Assert.IsType<ViewResult>(result);
        Assert.True(harness.Controller.ModelState.ContainsKey("FlatNumber"));
        Assert.Null(await harness.Users.FindByEmailAsync("nobody@building.com"));
    }

    [Fact]
    public async Task A_duplicate_email_is_rejected()
    {
        using var harness = await IdentityHarness.CreateAsync();

        var result = await harness.Controller.Create(new CreateUserViewModel
        {
            Email = IdentityHarness.AdminEmail,
            Role = "Staff",
            Password = "Another@123",
            ConfirmPassword = "Another@123"
        });

        Assert.IsType<ViewResult>(result);
        Assert.True(harness.Controller.ModelState.ContainsKey("Email"));
        Assert.Single(harness.Users.Users.Where(u => u.Email == IdentityHarness.AdminEmail));
    }

    [Fact]
    public async Task A_weak_password_is_reported_instead_of_creating_a_broken_login()
    {
        using var harness = await IdentityHarness.CreateAsync();

        var result = await harness.Controller.Create(new CreateUserViewModel
        {
            Email = "weak@building.com",
            Role = "Staff",
            Password = "123",
            ConfirmPassword = "123"
        });

        Assert.IsType<ViewResult>(result);
        Assert.NotEmpty(harness.Controller.ModelState[string.Empty]!.Errors);
        Assert.Null(await harness.Users.FindByEmailAsync("weak@building.com"));
    }

    [Fact]
    public async Task Moving_a_tenant_to_Staff_swaps_the_role_and_clears_the_flat()
    {
        using var harness = await IdentityHarness.CreateAsync();
        var tenant = await harness.AddUserAsync("tenant501@building.com", "Tenant", "Tenant@501", flatNumber: "501");

        var result = await harness.Controller.Edit(tenant.Id, new EditUserViewModel
        {
            Id = tenant.Id,
            Email = "tenant501@building.com",
            FullName = "Moved To Staff",
            Role = "Staff",
            StaffRole = "Plumber"
        });

        AssertRedirectsToIndex(result);

        var updated = await harness.Users.FindByIdAsync(tenant.Id);
        Assert.NotNull(updated);
        Assert.Null(updated!.FlatNumber);
        Assert.Equal("Plumber", updated.StaffRole);
        var roles = await harness.Users.GetRolesAsync(updated);
        Assert.Contains("Staff", roles);
        Assert.DoesNotContain("Tenant", roles);
    }

    [Fact]
    public async Task Editing_without_a_new_password_keeps_the_old_one()
    {
        using var harness = await IdentityHarness.CreateAsync();
        var tenant = await harness.AddUserAsync("tenant502@building.com", "Tenant", "Tenant@502", flatNumber: "502");

        await harness.Controller.Edit(tenant.Id, new EditUserViewModel
        {
            Id = tenant.Id,
            Email = "tenant502@building.com",
            FullName = "Renamed",
            Role = "Tenant",
            FlatNumber = "502"
        });

        var updated = await harness.Users.FindByIdAsync(tenant.Id);
        Assert.Equal("Renamed", updated!.FullName);
        Assert.True(await harness.Users.CheckPasswordAsync(updated, "Tenant@502"));
    }

    [Fact]
    public async Task Admin_can_reset_a_forgotten_password()
    {
        using var harness = await IdentityHarness.CreateAsync();
        var tenant = await harness.AddUserAsync("tenant503@building.com", "Tenant", "Tenant@503", flatNumber: "503");

        await harness.Controller.Edit(tenant.Id, new EditUserViewModel
        {
            Id = tenant.Id,
            Email = "tenant503@building.com",
            Role = "Tenant",
            FlatNumber = "503",
            NewPassword = "Naya@1234",
            ConfirmNewPassword = "Naya@1234"
        });

        var updated = await harness.Users.FindByIdAsync(tenant.Id);
        Assert.True(await harness.Users.CheckPasswordAsync(updated!, "Naya@1234"));
        Assert.False(await harness.Users.CheckPasswordAsync(updated!, "Tenant@503"));
    }

    [Fact]
    public async Task A_rejected_new_password_leaves_the_old_one_working()
    {
        using var harness = await IdentityHarness.CreateAsync();
        var tenant = await harness.AddUserAsync("tenant506@building.com", "Tenant", "Tenant@506", flatNumber: "506");

        var result = await harness.Controller.Edit(tenant.Id, new EditUserViewModel
        {
            Id = tenant.Id,
            Email = "tenant506@building.com",
            Role = "Tenant",
            FlatNumber = "506",
            NewPassword = "abc",
            ConfirmNewPassword = "abc"
        });

        Assert.IsType<ViewResult>(result);
        var unchanged = await harness.Users.FindByIdAsync(tenant.Id);
        Assert.True(await harness.Users.CheckPasswordAsync(unchanged!, "Tenant@506"));
    }

    [Fact]
    public async Task Blocking_a_login_locks_it_out_and_unblocking_restores_it()
    {
        using var harness = await IdentityHarness.CreateAsync();
        var tenant = await harness.AddUserAsync("tenant504@building.com", "Tenant", "Tenant@504", flatNumber: "504");

        await harness.Controller.ToggleActive(tenant.Id);
        var blocked = await harness.Users.FindByIdAsync(tenant.Id);
        Assert.True(await harness.Users.IsLockedOutAsync(blocked!));

        await harness.Controller.ToggleActive(tenant.Id);
        var restored = await harness.Users.FindByIdAsync(tenant.Id);
        Assert.False(await harness.Users.IsLockedOutAsync(restored!));
    }

    [Fact]
    public async Task Deleting_a_login_removes_it()
    {
        using var harness = await IdentityHarness.CreateAsync();
        var tenant = await harness.AddUserAsync("tenant505@building.com", "Tenant", "Tenant@505", flatNumber: "505");

        await harness.Controller.Delete(tenant.Id);

        Assert.Null(await harness.Users.FindByIdAsync(tenant.Id));
    }

    [Fact]
    public async Task The_signed_in_admin_cannot_delete_or_block_itself()
    {
        using var harness = await IdentityHarness.CreateAsync();

        await harness.Controller.Delete(harness.SignedInAdmin.Id);
        Assert.NotNull(await harness.Users.FindByIdAsync(harness.SignedInAdmin.Id));

        await harness.Controller.ToggleActive(harness.SignedInAdmin.Id);
        var stillActive = await harness.Users.FindByIdAsync(harness.SignedInAdmin.Id);
        Assert.False(await harness.Users.IsLockedOutAsync(stillActive!));
    }

    [Fact]
    public async Task The_last_Admin_cannot_be_deleted_blocked_or_demoted()
    {
        using var harness = await IdentityHarness.CreateAsync();
        // Someone else does the acting, so the "you cannot touch yourself" guard
        // is not what stops it — only the last-Admin rule is.
        var other = await harness.AddUserAsync("caretaker@building.com", "Staff", "Care@123", staffRole: "Watchman");
        harness.SignInAs(other);

        await harness.Controller.Delete(harness.SignedInAdmin.Id);
        Assert.NotNull(await harness.Users.FindByIdAsync(harness.SignedInAdmin.Id));

        await harness.Controller.ToggleActive(harness.SignedInAdmin.Id);
        Assert.False(await harness.Users.IsLockedOutAsync((await harness.Users.FindByIdAsync(harness.SignedInAdmin.Id))!));

        var demote = await harness.Controller.Edit(harness.SignedInAdmin.Id, new EditUserViewModel
        {
            Id = harness.SignedInAdmin.Id,
            Email = IdentityHarness.AdminEmail,
            Role = "Tenant",
            FlatNumber = "101"
        });

        Assert.IsType<ViewResult>(demote);
        var admin = await harness.Users.FindByIdAsync(harness.SignedInAdmin.Id);
        Assert.Contains("Admin", await harness.Users.GetRolesAsync(admin!));
    }

    [Fact]
    public async Task The_list_shows_every_login_with_its_role_and_status()
    {
        using var harness = await IdentityHarness.CreateAsync();
        var tenant = await harness.AddUserAsync("tenant601@building.com", "Tenant", "Tenant@601", flatNumber: "601");
        await harness.Controller.ToggleActive(tenant.Id);

        var view = Assert.IsType<ViewResult>(await harness.Controller.Index());
        var model = Assert.IsType<UsersIndexViewModel>(view.Model);

        Assert.Equal(1, model.AdminCount);
        Assert.Equal(1, model.TenantCount);
        Assert.Equal(1, model.BlockedCount);

        var row = model.Users.Single(u => u.Email == "tenant601@building.com");
        Assert.Equal("Tenant", row.Role);
        Assert.Equal("601", row.FlatNumber);
        Assert.True(row.IsLockedOut);
    }

    private static void AssertRedirectsToIndex(IActionResult result)
    {
        var redirect = Assert.IsType<RedirectToActionResult>(result);
        Assert.Equal("Index", redirect.ActionName);
    }

    /// <summary>
    /// Wires a real <see cref="UserManager{TUser}"/> / <see cref="RoleManager{TRole}"/>
    /// over the migrated SQLite test database and hands back a controller that is
    /// already "signed in" as an Admin.
    /// </summary>
    private sealed class IdentityHarness : IDisposable
    {
        public const string AdminEmail = "admin@building.com";

        private readonly TestDatabase _db;
        private readonly ServiceProvider _services;

        private IdentityHarness(TestDatabase db, ServiceProvider services, UsersController controller,
            UserManager<ApplicationUser> users, ApplicationUser signedInAdmin)
        {
            _db = db;
            _services = services;
            Controller = controller;
            Users = users;
            SignedInAdmin = signedInAdmin;
        }

        public UsersController Controller { get; }
        public UserManager<ApplicationUser> Users { get; }
        public ApplicationUser SignedInAdmin { get; }

        public static async Task<IdentityHarness> CreateAsync()
        {
            var db = TestDatabase.CreateMigrated();

            var provider = TestIdentity.Build(db.Context);
            var users = provider.GetRequiredService<UserManager<ApplicationUser>>();
            var roles = provider.GetRequiredService<RoleManager<IdentityRole>>();

            foreach (var role in UsersController.Roles)
            {
                await roles.CreateAsync(new IdentityRole(role));
            }

            var admin = new ApplicationUser { UserName = AdminEmail, Email = AdminEmail, EmailConfirmed = true };
            await users.CreateAsync(admin, "Admin@123");
            await users.AddToRoleAsync(admin, "Admin");

            var controller = new UsersController(users, roles, db.Context);
            var harness = new IdentityHarness(db, provider, controller, users, admin);
            harness.SignInAs(admin);
            return harness;
        }

        public async Task<ApplicationUser> AddUserAsync(string email, string role, string password,
            string? flatNumber = null, string? staffRole = null)
        {
            var user = new ApplicationUser
            {
                UserName = email,
                Email = email,
                EmailConfirmed = true,
                FlatNumber = flatNumber,
                StaffRole = staffRole
            };
            var created = await Users.CreateAsync(user, password);
            Assert.True(created.Succeeded, string.Join(" ", created.Errors.Select(e => e.Description)));
            await Users.AddToRoleAsync(user, role);
            return user;
        }

        public void SignInAs(ApplicationUser user)
        {
            var identity = new ClaimsIdentity(new[]
            {
                new Claim(ClaimTypes.NameIdentifier, user.Id),
                new Claim(ClaimTypes.Name, user.UserName!)
            }, "Test");

            // No RequestServices: ControllerBase.Url then stays null instead of
            // demanding the full MVC routing stack these unit tests do not need.
            var httpContext = new DefaultHttpContext
            {
                User = new ClaimsPrincipal(identity)
            };

            Controller.ControllerContext = new ControllerContext { HttpContext = httpContext };
            Controller.TempData = new TempDataDictionary(httpContext, new NoopTempDataProvider());
        }

        public void Dispose()
        {
            _services.Dispose();
            _db.Dispose();
        }
    }

    private sealed class NoopTempDataProvider : ITempDataProvider
    {
        public IDictionary<string, object> LoadTempData(HttpContext context) => new Dictionary<string, object>();

        public void SaveTempData(HttpContext context, IDictionary<string, object> values)
        {
        }
    }
}
