using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class WaterController : Controller
{
    private readonly ApplicationDbContext _db;

    public WaterController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var tankers = await _db.WaterTankers.OrderByDescending(t => t.Date).ToListAsync();
        var bills = await _db.MunicipalWaterBills.OrderByDescending(b => b.Month).ToListAsync();
        ViewBag.Tankers = tankers;
        ViewBag.Bills = bills;
        ViewBag.TotalTankerCost = tankers.Sum(t => t.Amount);
        ViewBag.TotalBillCost = bills.Sum(b => b.Amount);
        ViewBag.Total = tankers.Sum(t => t.Amount) + bills.Sum(b => b.Amount);
        return View();
    }

    public IActionResult CreateTanker() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CreateTanker(WaterTanker tanker)
    {
        if (ModelState.IsValid)
        {
            _db.WaterTankers.Add(tanker);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(tanker);
    }

    public IActionResult CreateBill() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CreateBill(MunicipalWaterBill bill)
    {
        if (ModelState.IsValid)
        {
            _db.MunicipalWaterBills.Add(bill);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(bill);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ToggleBillPaid(int id)
    {
        var bill = await _db.MunicipalWaterBills.FindAsync(id);
        if (bill != null)
        {
            bill.Status = bill.Status == PaymentStatus.Paid ? PaymentStatus.Pending : PaymentStatus.Paid;
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ToggleTankerPaid(int id)
    {
        var tanker = await _db.WaterTankers.FindAsync(id);
        if (tanker != null)
        {
            tanker.PaymentStatus = tanker.PaymentStatus == PaymentStatus.Paid ? PaymentStatus.Pending : PaymentStatus.Paid;
            await _db.SaveChangesAsync();
            _db.Expenses.Add(new Expense
            {
                Date = tanker.Date,
                Category = ExpenseCategory.Water,
                Description = $"Tanker — {tanker.TankerSize}L ({tanker.DriverName})",
                Amount = tanker.Amount,
                HasBill = tanker.PaymentStatus == PaymentStatus.Paid
            });
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }
}
