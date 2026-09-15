using System.Security.Claims;
using BuildingManagement.Controllers;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using Xunit;

namespace BuildingManagement.Tests;

/// <summary>
/// A tenant can print their own rent receipt. The id in the URL is guessable, so the
/// flat check is the thing that stops one tenant reading another one's receipt.
/// </summary>
public class TenantReceiptTests
{
    private static readonly DateTime May = new(2026, 5, 1);

    [Fact]
    public async Task A_tenant_can_print_their_own_receipt()
    {
        using var db = TestDatabase.CreateMigrated();
        using var services = TestIdentity.Build(db.Context);
        await SeedTwoFlatsWithPaymentsAsync(db);

        var controller = await BuildControllerAsync(db, services, "101");
        var view = Assert.IsType<ViewResult>(await controller.Receipt(1));
        var payment = Assert.IsType<RentPayment>(view.Model);

        Assert.Equal("101", payment.Flat!.FlatNumber);
    }

    [Fact]
    public async Task A_tenant_cannot_open_another_flats_receipt()
    {
        using var db = TestDatabase.CreateMigrated();
        using var services = TestIdentity.Build(db.Context);
        await SeedTwoFlatsWithPaymentsAsync(db);

        var controller = await BuildControllerAsync(db, services, "101");

        Assert.IsType<NotFoundResult>(await controller.Receipt(2)); // flat 102's payment
    }

    [Fact]
    public async Task A_login_with_no_flat_gets_nothing()
    {
        using var db = TestDatabase.CreateMigrated();
        using var services = TestIdentity.Build(db.Context);
        await SeedTwoFlatsWithPaymentsAsync(db);

        var controller = await BuildControllerAsync(db, services, flatNumber: null);

        Assert.IsType<NotFoundResult>(await controller.Receipt(1));
    }

    private static async Task SeedTwoFlatsWithPaymentsAsync(TestDatabase db)
    {
        db.Context.Flats.AddRange(
            new Flat { FlatNumber = "101", TenantName = "Rahul", MonthlyRent = 12000m, Status = FlatStatus.Active },
            new Flat { FlatNumber = "102", TenantName = "Priya", MonthlyRent = 10000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();

        db.Context.RentPayments.AddRange(
            new RentPayment { FlatId = 1, Month = May, Amount = 12000m, Status = RentStatus.Paid },
            new RentPayment { FlatId = 2, Month = May, Amount = 10000m, Status = RentStatus.Paid });
        await db.Context.SaveChangesAsync();
    }

    private static async Task<TenantPortalController> BuildControllerAsync(
        TestDatabase db, ServiceProvider services, string? flatNumber)
    {
        var users = services.GetRequiredService<UserManager<ApplicationUser>>();
        var email = $"tenant{flatNumber ?? "none"}@building.com";
        var user = new ApplicationUser
        {
            UserName = email,
            Email = email,
            EmailConfirmed = true,
            FlatNumber = flatNumber
        };
        Assert.True((await users.CreateAsync(user, "Tenant@123")).Succeeded);

        var identity = new ClaimsIdentity(new[]
        {
            new Claim(ClaimTypes.NameIdentifier, user.Id),
            new Claim(ClaimTypes.Name, user.UserName!)
        }, "Test");

        return new TenantPortalController(db.Context, users)
        {
            ControllerContext = new ControllerContext
            {
                HttpContext = new DefaultHttpContext { User = new ClaimsPrincipal(identity) }
            }
        };
    }
}
