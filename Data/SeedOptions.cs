namespace BuildingManagement.Data;

/// <summary>
/// Controls what <see cref="DbSeeder"/> puts into a fresh database.
/// Demo flats, demo staff and the well-known demo logins are development-only;
/// a production database starts empty except for the roles and one Admin login.
/// </summary>
public sealed class SeedOptions
{
    public const string DefaultAdminEmail = "admin@building.com";

    /// <summary>Demo flats, tenants, staff, water, expenses… — never in production.</summary>
    public bool IncludeDemoData { get; init; }

    /// <summary>Email of the first Admin, created only when no Admin exists yet.</summary>
    public string AdminEmail { get; init; } = DefaultAdminEmail;

    /// <summary>
    /// Password for that first Admin. Leave null to let the seeder pick:
    /// the demo password in development, a generated one (written to the log)
    /// in production.
    /// </summary>
    public string? AdminPassword { get; init; }
}
