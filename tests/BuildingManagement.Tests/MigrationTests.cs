using System.Data;
using BuildingManagement.Data;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace BuildingManagement.Tests;

public class MigrationTests
{
    [Fact]
    public void Migrations_create_every_application_table()
    {
        using var db = TestDatabase.CreateMigrated();

        var tables = TableNames(db.Context);

        Assert.Contains("Flats", tables);
        Assert.Contains("Staff", tables);
        Assert.Contains("RentPayments", tables);
        Assert.Contains("ParkingSlots", tables);
        Assert.Contains("WaterTankers", tables);
        Assert.Contains("MunicipalWaterBills", tables);
        Assert.Contains("Complaints", tables);
        Assert.Contains("Expenses", tables);
        Assert.Contains("SalarySheets", tables);
        Assert.Contains("Notices", tables);
        Assert.Contains("Visitors", tables);
        Assert.Contains("Vendors", tables);
        Assert.Contains("AspNetUsers", tables);
        Assert.Contains("AspNetRoles", tables);
    }

    [Fact]
    public void Migrations_leave_nothing_pending()
    {
        using var db = TestDatabase.CreateMigrated();

        Assert.Empty(db.Context.Database.GetPendingMigrations());
        Assert.NotEmpty(db.Context.Database.GetAppliedMigrations());
    }

    [Fact]
    public void Migrated_schema_matches_the_current_model()
    {
        // Guards the usual trap: a model edit shipped without `dotnet ef migrations add`.
        // The schema the migrations build must equal the one the model itself describes.
        using var migrated = TestDatabase.CreateMigrated();
        using var fromModel = TestDatabase.CreateFromModel();

        var migratedColumns = Columns(migrated.Context);
        var modelColumns = Columns(fromModel.Context);

        var missing = modelColumns.Except(migratedColumns).ToList();
        var extra = migratedColumns.Except(modelColumns).ToList();

        Assert.True(
            missing.Count == 0 && extra.Count == 0,
            $"Schema drift — run: dotnet ef migrations add <Name>.{Environment.NewLine}" +
            $"Missing from migrations: {string.Join(", ", missing)}{Environment.NewLine}" +
            $"Only in migrations: {string.Join(", ", extra)}");
    }

    [Fact]
    public async Task DbInitializer_baselines_a_legacy_EnsureCreated_database()
    {
        using var db = TestDatabase.CreateLegacy();

        Assert.Empty(await db.Context.Database.GetAppliedMigrationsAsync());

        await DbInitializer.MigrateAsync(db.Context);

        // The first migration is stamped as already there; the later ones really run.
        var applied = (await db.Context.Database.GetAppliedMigrationsAsync()).ToList();
        Assert.Equal(db.Context.Database.GetMigrations(), applied);
        Assert.Empty(await db.Context.Database.GetPendingMigrationsAsync());
        // The pre-existing data-bearing schema must survive untouched.
        Assert.Contains("Flats", TableNames(db.Context));
    }

    [Fact]
    public async Task DbInitializer_keeps_data_in_a_legacy_database()
    {
        using var db = TestDatabase.CreateLegacy();
        db.Context.Flats.Add(new Models.Flat { FlatNumber = "A-101", MonthlyRent = 11000m });
        await db.Context.SaveChangesAsync();

        await DbInitializer.MigrateAsync(db.Context);

        var flat = Assert.Single(db.Context.Flats);
        Assert.Equal("A-101", flat.FlatNumber);
    }

    [Fact]
    public async Task DbInitializer_migrates_a_brand_new_database()
    {
        using var db = TestDatabase.CreateFromModel();
        // Drop everything so the connection points at an empty database.
        await db.Context.Database.EnsureDeletedAsync();

        await DbInitializer.MigrateAsync(db.Context);

        Assert.Empty(await db.Context.Database.GetPendingMigrationsAsync());
        Assert.Contains("Flats", TableNames(db.Context));
    }

    private static List<string> TableNames(DbContext context) =>
        Query(context, "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name;");

    /// <summary>Every column as "Table.Column type notnull", so drift shows up as a readable diff.</summary>
    private static List<string> Columns(DbContext context) => Query(
        context,
        """
        SELECT m.name || '.' || i.name || ' ' || i.type || ' notnull=' || i."notnull"
        FROM sqlite_master AS m
        JOIN pragma_table_info(m.name) AS i
        WHERE m.type = 'table' AND m.name NOT LIKE 'sqlite_%' AND m.name <> '__EFMigrationsHistory'
        ORDER BY 1;
        """);

    private static List<string> Query(DbContext context, string sql)
    {
        var connection = context.Database.GetDbConnection();
        if (connection.State != ConnectionState.Open) connection.Open();

        using var command = connection.CreateCommand();
        command.CommandText = sql;

        var rows = new List<string>();
        using var reader = command.ExecuteReader();
        while (reader.Read()) rows.Add(reader.GetString(0));
        return rows;
    }
}
