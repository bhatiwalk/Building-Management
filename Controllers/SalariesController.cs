using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class SalariesController : Controller
{
    private readonly ApplicationDbContext _db;

    public SalariesController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index(int? month, int? year)
    {
        var target = new DateTime(year ?? DateTime.Today.Year, month ?? DateTime.Today.Month, 1);
        var sheets = await _db.SalarySheets
            .Include(s => s.Staff)
            .Where(s => s.Month == target)
            .OrderBy(s => s.Staff!.Name)
            .ToListAsync();

        // Generate default sheets for staff not yet present for the month
        var staff = await _db.Staff.ToListAsync();
        var existingStaffIds = sheets.Select(s => s.StaffId).ToHashSet();
        foreach (var s in staff.Where(s => !existingStaffIds.Contains(s.Id)))
        {
            // Same tracked sheet on the page, so Pay / Slip / Delete get its real Id.
            var sheet = new SalarySheet
            {
                StaffId = s.Id,
                Staff = s,
                Month = target,
                BasicSalary = s.MonthlySalary,
                NetPay = s.MonthlySalary
            };
            _db.SalarySheets.Add(sheet);
            sheets.Add(sheet);
        }
        await _db.SaveChangesAsync();

        ViewBag.Month = target;
        return View(sheets);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> MarkPaid(int id)
    {
        var sheet = await _db.SalarySheets.FindAsync(id);
        if (sheet != null)
        {
            sheet.Status = PaymentStatus.Paid;
            sheet.DatePaid = DateTime.Today;
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index), new { month = sheet?.Month.Month, year = sheet?.Month.Year });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdateDeduction(int id, decimal deductions, string? notes)
    {
        var sheet = await _db.SalarySheets.FindAsync(id);
        if (sheet != null)
        {
            sheet.Deductions = deductions;
            sheet.NetPay = sheet.BasicSalary - deductions;
            sheet.Notes = notes;
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index), new { month = sheet?.Month.Month, year = sheet?.Month.Year });
    }

    /// <summary>
    /// Removes a salary sheet — for a wrong entry, or for someone who did not work
    /// that month. Staff still on the payroll get a fresh sheet the next time the
    /// month is opened.
    /// </summary>
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var sheet = await _db.SalarySheets.FindAsync(id);
        if (sheet == null) return NotFound();

        var month = sheet.Month;
        _db.SalarySheets.Remove(sheet);
        await _db.SaveChangesAsync();
        return RedirectToAction(nameof(Index), new { month = month.Month, year = month.Year });
    }

    /// <summary>Printable salary slip for one staff member and month.</summary>
    public async Task<IActionResult> Slip(int id)
    {
        var sheet = await _db.SalarySheets
            .Include(s => s.Staff)
            .FirstOrDefaultAsync(s => s.Id == id);

        if (sheet == null) return NotFound();
        return View(sheet);
    }
}
