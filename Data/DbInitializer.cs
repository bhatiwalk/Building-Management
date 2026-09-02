using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;

namespace BuildingManagement.Data;

/// <summary>
/// Applies EF Core migrations at startup. Databases created by the older
/// <c>EnsureCreated()</c> startup path have no migration history, so the first
/// migration is stamped as already applied (baselined) before migrating —
/// otherwise EF would try to re-create tables that already exist.
/// </summary>
public static class DbInitializer
{
    public static async Task MigrateAsync(ApplicationDbContext db)
    {
        await BaselineLegacyDatabaseAsync(db);
        await db.Database.MigrateAsync();
    }

    private static async Task BaselineLegacyDatabaseAsync(ApplicationDbContext db)
    {
        if (!await db.Database.CanConnectAsync()) return;
        if ((await db.Database.GetAppliedMigrationsAsync()).Any()) return;

        // No history rows. Either a brand-new database (nothing to baseline) or a
        // legacy EnsureCreated() one that already carries the full initial schema.
        if (!await TableExistsAsync(db, "Flats")) return;

        var first = db.Database.GetMigrations().FirstOrDefault();
        if (first == null) return;

        await db.Database.ExecuteSqlRawAsync(
            """
            CREATE TABLE IF NOT EXISTS "__EFMigrationsHistory" (
                "MigrationId" TEXT NOT NULL CONSTRAINT "PK___EFMigrationsHistory" PRIMARY KEY,
                "ProductVersion" TEXT NOT NULL
            );
            """);

        await db.Database.ExecuteSqlRawAsync(
            """
            INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
            VALUES ({0}, {1});
            """,
            first, ProductInfo.GetVersion());
    }

    private static async Task<bool> TableExistsAsync(ApplicationDbContext db, string table)
    {
        var connection = db.Database.GetDbConnection();
        if (connection.State != System.Data.ConnectionState.Open)
            await connection.OpenAsync();

        await using var command = connection.CreateCommand();
        command.CommandText = "SELECT COUNT(*) FROM sqlite_master WHERE type = 'table' AND name = $name;";
        var parameter = command.CreateParameter();
        parameter.ParameterName = "$name";
        parameter.Value = table;
        command.Parameters.Add(parameter);

        return Convert.ToInt64(await command.ExecuteScalarAsync()) > 0;
    }
}
