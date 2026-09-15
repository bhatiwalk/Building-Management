using BuildingManagement.Data;
using BuildingManagement.Models;
using BuildingManagement.Models.ViewModels;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class ReportsController : Controller
{
    private readonly ApplicationDbContext _db;

    public ReportsController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index(int? month, int? year)
    {
        var target = new DateTime(year ?? DateTime.Today.Year, month ?? DateTime.Today.Month, 1);
        var expenses = await _db.Expenses.Where(e => e.Date >= target && e.Date < target.AddMonths(1)).ToListAsync();
        var salaries = await _db.SalarySheets.Where(s => s.Month == target).ToListAsync();
        var bills = await _db.MunicipalWaterBills.Where(b => b.Month >= target && b.Month < target.AddMonths(1)).ToListAsync();

        // Income is money that actually arrived, not money that was billed — so the
        // Net Profit line means cash in hand. What is still owed shows separately.
        var rentRows = await _db.RentPayments.Where(r => r.Month == target).ToListAsync();
        var rentBilled = rentRows.Sum(r => r.Amount);
        var rentIncome = rentRows.Where(r => r.Status == RentStatus.Paid).Sum(r => r.Amount);
        var rentOutstanding = rentRows.Where(r => r.Status != RentStatus.Paid).Sum(r => r.Amount);

        var totalExpense = expenses.Sum(e => e.Amount);

        var pendingTankers = await _db.WaterTankers
            .Where(t => t.PaymentStatus == PaymentStatus.Pending && t.Date >= target && t.Date < target.AddMonths(1))
            .ToListAsync();
        var pendingSalaries = salaries.Where(s => s.Status == PaymentStatus.Pending).ToList();

        var vm = new ReportViewModel
        {
            Month = target,
            RentBilled = rentBilled,
            RentIncome = rentIncome,
            DepositIncome = 0,
            TotalIncome = rentIncome,
            StaffSalary = salaries.Sum(s => s.NetPay),
            WaterExpense = expenses.Where(e => e.Category == ExpenseCategory.Water).Sum(e => e.Amount) + bills.Sum(b => b.Amount),
            ElectricityExpense = expenses.Where(e => e.Category == ExpenseCategory.Electricity).Sum(e => e.Amount),
            MaintenanceExpense = expenses.Where(e => e.Category == ExpenseCategory.Maintenance).Sum(e => e.Amount),
            CleaningExpense = expenses.Where(e => e.Category == ExpenseCategory.Cleaning).Sum(e => e.Amount),
            OtherExpense = expenses.Where(e => e.Category == ExpenseCategory.Other || e.Category == ExpenseCategory.Security || e.Category == ExpenseCategory.Gardening).Sum(e => e.Amount),
            TotalExpense = totalExpense + bills.Sum(b => b.Amount),
            OverdueRent = rentOutstanding,
            PendingTanker = pendingTankers.Sum(t => t.Amount),
            PendingSalary = pendingSalaries.Sum(s => s.NetPay)
        };

        return View(vm);
    }
}
