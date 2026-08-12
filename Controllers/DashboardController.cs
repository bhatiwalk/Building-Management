using BuildingManagement.Data;
using BuildingManagement.Models;
using BuildingManagement.Models.ViewModels;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class DashboardController : Controller
{
    private readonly ApplicationDbContext _db;

    public DashboardController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var flats = await _db.Flats.OrderBy(f => f.FlatNumber).ToListAsync();
        var currentMonthStart = new DateTime(DateTime.Today.Year, DateTime.Today.Month, 1);
        var rentPayments = await _db.RentPayments
            .Where(r => r.Month == currentMonthStart)
            .ToListAsync();
        var expenses = await _db.Expenses.Where(e => e.Date >= currentMonthStart && e.Date < currentMonthStart.AddMonths(1)).ToListAsync();
        var complaints = await _db.Complaints.OrderByDescending(c => c.CreatedAt).Take(5).ToListAsync();
        var staffCount = await _db.Staff.CountAsync();
        var tankers = await _db.WaterTankers.Where(t => t.Date >= currentMonthStart && t.Date < currentMonthStart.AddMonths(1)).ToListAsync();
        var municipalBills = await _db.MunicipalWaterBills.Where(b => b.Month >= currentMonthStart && b.Month < currentMonthStart.AddMonths(1)).ToListAsync();

        var rentCollected = rentPayments.Where(r => r.Status == RentStatus.Paid).Sum(r => r.Amount);
        var paidFlats = rentPayments.Where(r => r.Status == RentStatus.Paid).ToList();
        var overdueFlats = rentPayments.Where(r => r.Status == RentStatus.Overdue).ToList();
        var overdueRent = overdueFlats.Sum(r => r.Amount);

        var waterExpense = expenses.Where(e => e.Category == ExpenseCategory.Water).Sum(e => e.Amount)
                         + municipalBills.Where(b => b.Status == PaymentStatus.Pending).Sum(b => b.Amount);

        var netIncome = rentCollected - expenses.Sum(e => e.Amount);

        var vm = new DashboardViewModel
        {
            TotalFlats = flats.Count,
            OccupiedFlats = flats.Count(f => f.Status != FlatStatus.Vacant),
            VacantFlats = flats.Count(f => f.Status == FlatStatus.Vacant),
            TotalRentCollected = rentCollected,
            OverdueRent = overdueRent,
            OverdueCount = overdueFlats.Count,
            StaffCount = staffCount,
            WaterExpense = waterExpense,
            TankerCount = tankers.Count,
            OpenComplaints = complaints.Count(c => c.Status == ComplaintStatus.Open),
            InProgressComplaints = complaints.Count(c => c.Status == ComplaintStatus.InProgress),
            TotalDeposit = flats.Sum(f => f.SecurityDeposit),
            NetIncome = netIncome,
            Flats = flats,
            RecentComplaints = complaints,
            FlatsPaidCount = paidFlats.Count,
            FlatsUnpaidCount = flats.Count(f => f.Status != FlatStatus.Vacant) - paidFlats.Count
        };

        return View(vm);
    }
}