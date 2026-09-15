namespace BuildingManagement.Data;

/// <summary>
/// Controls what <see cref="DbSeeder"/> puts into a fresh database: the three roles
/// and one Admin login. Nothing else — every flat, staff member and login after
/// that is created by the Admin from inside the app.
/// </summary>
public sealed class SeedOptions
{
    public const string DefaultAdminEmail = "admin@example.com";

    /// <summary>Email of the first Admin, created only when no Admin exists yet.</summary>
    public string AdminEmail { get; init; } = DefaultAdminEmail;

    /// <summary>
    /// Password for that first Admin. Leave null to have one generated and written
    /// to the log once.
    /// </summary>
    public string? AdminPassword { get; init; }
}
