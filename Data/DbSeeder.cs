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
        var userManager = services.GetRequiredService<UserManager<ApplicationUser>>();
        var roleManager = services.GetRequiredService<RoleManager<IdentityRole>>();
        var logger = services.GetRequiredService<ILoggerFactory>().CreateLogger(typeof(DbSeeder));

        // ---- Roles + the first Admin: always, in every environment ----
        foreach (var role in new[] { "Admin", "Staff", "Tenant" })
        {
            if (!await roleManager.RoleExistsAsync(role))
            {
                await roleManager.CreateAsync(new IdentityRole(role));
            }
        }

        await EnsureFirstAdminAsync(userManager, options, logger);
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
            password = GeneratePassword();
            generated = true;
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
                "Set Seed:AdminPassword (env var Seed__AdminPassword) to choose it yourself.",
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
