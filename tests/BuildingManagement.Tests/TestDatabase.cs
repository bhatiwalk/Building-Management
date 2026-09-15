using BuildingManagement.Data;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

namespace BuildingManagement.Tests;

/// <summary>
/// A throwaway SQLite database held in memory for the lifetime of one test.
/// Real SQLite (not the InMemory provider) so unique indexes, column types and
/// the migrations themselves are actually exercised.
/// </summary>
public sealed class TestDatabase : IDisposable
{
    private readonly SqliteConnection _connection;

    private TestDatabase(SqliteConnection connection, ApplicationDbContext context)
    {
        _connection = connection;
        Context = context;
    }

    public ApplicationDbContext Context { get; }

    /// <summary>Creates the schema by running the EF Core migrations.</summary>
    public static TestDatabase CreateMigrated()
    {
        var (connection, context) = Open();
        context.Database.Migrate();
        return new TestDatabase(connection, context);
    }

    /// <summary>
    /// Creates the schema straight from the current model (<c>EnsureCreated</c>) —
    /// the reference the migrations are compared against for drift.
    /// </summary>
    public static TestDatabase CreateFromModel()
    {
        var (connection, context) = Open();
        context.Database.EnsureCreated();
        return new TestDatabase(connection, context);
    }

    /// <summary>
    /// Reproduces a database from before migrations existed: the schema of the very
    /// first migration, with no <c>__EFMigrationsHistory</c> at all — the exact shape
    /// <see cref="DbInitializer"/> has to baseline. Building it from the first
    /// migration (rather than the current model) keeps it honest as later migrations
    /// are added, because a real legacy database predates every one of them.
    /// </summary>
    public static TestDatabase CreateLegacy()
    {
        var (connection, context) = Open();

        var first = context.Database.GetMigrations().First();
        context.GetService<IMigrator>().Migrate(first);
        context.Database.ExecuteSqlRaw("DROP TABLE \"__EFMigrationsHistory\";");

        return new TestDatabase(connection, context);
    }

    private static (SqliteConnection, ApplicationDbContext) Open()
    {
        var connection = new SqliteConnection("DataSource=:memory:");
        connection.Open();

        var options = new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseSqlite(connection)
            .Options;

        return (connection, new ApplicationDbContext(options));
    }

    public void Dispose()
    {
        Context.Dispose();
        _connection.Dispose();
    }
}
