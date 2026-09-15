using System.Globalization;
using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Data.Sqlite;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddControllersWithViews();

// The SQLite file is resolved against the content root, so the database does not
// move when the app is started from a different working directory (systemd, IIS…).
var connectionString = ResolveSqliteConnectionString(
    builder.Configuration.GetConnectionString("DefaultConnection") ?? "Data Source=buildingmanagement.db",
    builder.Environment.ContentRootPath);

builder.Services.AddDbContext<ApplicationDbContext>(options =>
    options.UseSqlite(connectionString));

// Keys for auth cookies live on disk. Without this they are regenerated on every
// restart and every signed-in user is silently logged out after a deploy.
var keyDirectory = Directory.CreateDirectory(
    builder.Configuration["DataProtection:KeyPath"]
    ?? Path.Combine(builder.Environment.ContentRootPath, "keys"));

builder.Services.AddDataProtection()
    .PersistKeysToFileSystem(keyDirectory)
    .SetApplicationName("BuildingManagement");

// Behind a reverse proxy (Nginx/Apache) the original scheme and client IP arrive
// as headers. Without this the app thinks every request is plain http from the
// proxy itself, which breaks https redirects and secure cookies.
builder.Services.Configure<ForwardedHeadersOptions>(options =>
{
    options.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
    // Kestrel is expected to listen on localhost only, so the proxy is whatever
    // reaches it. Clearing these accepts the headers from that local proxy.
    options.KnownNetworks.Clear();
    options.KnownProxies.Clear();
});

builder.Services.AddIdentity<ApplicationUser, IdentityRole>(options =>
{
    options.Password.RequireNonAlphanumeric = false;
    options.Password.RequireUppercase = false;
    options.SignIn.RequireConfirmedAccount = false;
})
.AddEntityFrameworkStores<ApplicationDbContext>();

builder.Services.ConfigureApplicationCookie(options =>
{
    options.LoginPath = "/Account/Login";
    options.LogoutPath = "/Account/Logout";
    options.AccessDeniedPath = "/Account/AccessDenied";
});

var app = builder.Build();

using (var scope = app.Services.CreateScope())
{
    var services = scope.ServiceProvider;
    var context = services.GetRequiredService<ApplicationDbContext>();
    await DbInitializer.MigrateAsync(context);
    await DbSeeder.SeedAsync(services, new SeedOptions
    {
        // Demo flats/tenants/staff only where they are asked for — off in production.
        IncludeDemoData = builder.Configuration.GetValue("Seed:DemoData", builder.Environment.IsDevelopment()),
        AdminEmail = builder.Configuration["Seed:AdminEmail"] ?? SeedOptions.DefaultAdminEmail,
        AdminPassword = builder.Configuration["Seed:AdminPassword"]
    });
}

// Must run before anything that reads the scheme or the client IP.
app.UseForwardedHeaders();

// Configure the HTTP request pipeline.
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Home/Error");
    app.UseHsts();
    app.UseHttpsRedirection();
}

app.UseStaticFiles();

app.Use(async (context, next) =>
{
    var lang = context.Request.Cookies["lang"];
    var culture = lang == "mr" ? "mr-IN" : "en-US";
    CultureInfo.CurrentCulture = CultureInfo.CurrentUICulture = new CultureInfo(culture);
    await next();
});

app.UseRouting();

app.UseAuthentication();
app.UseAuthorization();

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Dashboard}/{action=Index}/{id?}");

app.Run();

// Turns a relative "Data Source" into an absolute path under the content root and
// makes sure the folder exists. Absolute paths and in-memory databases pass through.
static string ResolveSqliteConnectionString(string connectionString, string contentRootPath)
{
    var csb = new SqliteConnectionStringBuilder(connectionString);
    var dataSource = csb.DataSource;

    if (string.IsNullOrWhiteSpace(dataSource)
        || dataSource.Equals(":memory:", StringComparison.OrdinalIgnoreCase)
        || Path.IsPathRooted(dataSource))
    {
        return connectionString;
    }

    var absolute = Path.GetFullPath(Path.Combine(contentRootPath, dataSource));
    var directory = Path.GetDirectoryName(absolute);
    if (!string.IsNullOrEmpty(directory))
    {
        Directory.CreateDirectory(directory);
    }

    csb.DataSource = absolute;
    return csb.ToString();
}
