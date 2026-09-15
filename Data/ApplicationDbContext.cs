using BuildingManagement.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Data;

public class ApplicationDbContext : IdentityDbContext<ApplicationUser>
{
    public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
        : base(options)
    {
    }

    public DbSet<Flat> Flats => Set<Flat>();
    public DbSet<Staff> Staff => Set<Staff>();
    public DbSet<WaterTanker> WaterTankers => Set<WaterTanker>();
    public DbSet<MunicipalWaterBill> MunicipalWaterBills => Set<MunicipalWaterBill>();
    public DbSet<Complaint> Complaints => Set<Complaint>();
    public DbSet<Expense> Expenses => Set<Expense>();
    public DbSet<SalarySheet> SalarySheets => Set<SalarySheet>();
    public DbSet<Notice> Notices => Set<Notice>();
    public DbSet<RentPayment> RentPayments => Set<RentPayment>();
    public DbSet<ParkingSlot> ParkingSlots => Set<ParkingSlot>();
    public DbSet<Visitor> Visitors => Set<Visitor>();
    public DbSet<Vendor> Vendors => Set<Vendor>();

    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);

        builder.Entity<SalarySheet>()
            .HasOne(s => s.Staff)
            .WithMany()
            .HasForeignKey(s => s.StaffId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.Entity<RentPayment>()
            .HasOne(r => r.Flat)
            .WithMany()
            .HasForeignKey(r => r.FlatId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.Entity<RentPayment>()
            .HasIndex(r => new { r.FlatId, r.Month })
            .IsUnique();

        // At most one auto-booked expense per water tanker.
        builder.Entity<Expense>()
            .HasIndex(e => e.WaterTankerId)
            .IsUnique()
            .HasFilter("\"WaterTankerId\" IS NOT NULL");
    }
}