using BuildingManagement.Data;
using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;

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
    /// Creates the schema the legacy way (<c>EnsureCreated</c>), leaving no migration
    /// history — the exact shape <see cref="DbInitializer"/> has to baseline.
    /// </summary>
    public static TestDatabase CreateLegacy()
    {
        var (connection, context) = Open();
        context.Database.EnsureCreated();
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
