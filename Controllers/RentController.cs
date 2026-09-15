using BuildingManagement.Data;
using BuildingManagement.Models;
using BuildingManagement.Models.ViewModels;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class RentController : Controller
{
    private readonly ApplicationDbContext _db;

    public RentController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index(int? month, int? year)
    {
        var target = new DateTime(year ?? DateTime.Today.Year, month ?? DateTime.Today.Month, 1);
        var flats = await _db.Flats.OrderBy(f => f.FlatNumber).ToListAsync();
        var payments = await _db.RentPayments
            .Include(r => r.Flat)
            .Where(r => r.Month == target)
            .ToListAsync();

        // Ensure each occupied flat has a row for the month
        var existing = payments.Select(p => p.FlatId).ToHashSet();
        foreach (var flat in flats.Where(f => f.Status != FlatStatus.Vacant && !existing.Contains(f.Id)))
        {
            // The same tracked row goes to the page, so it carries its real Id after
            // saving — a separate copy would render Collect/Receipt links to id 0.
            var row = new RentPayment
            {
                FlatId = flat.Id,
                Flat = flat,
                Month = target,
                Amount = flat.MonthlyRent,
                Status = flat.Status == FlatStatus.Pending ? RentStatus.Overdue : RentStatus.Pending
            };
            _db.RentPayments.Add(row);
            payments.Add(row);
        }
        await _db.SaveChangesAsync();

        var vm = new RentIndexViewModel
        {
            Month = target,
            Flats = flats,
            Payments = payments.OrderBy(p => p.Flat?.FlatNumber).ToList()
        };
        return View(vm);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> MarkPaid(int id, string paymentMethod, DateTime? paidDate, string? txnId, string? notes)
    {
        var payment = await _db.RentPayments.FindAsync(id);
        if (payment == null) return NotFound();

        payment.Status = RentStatus.Paid;
        payment.PaymentMethod = string.IsNullOrWhiteSpace(paymentMethod) ? "Cash" : paymentMethod;
        payment.PaidDate = paidDate ?? DateTime.Today;
        payment.TxnId = string.IsNullOrWhiteSpace(txnId) ? $"RCT-{DateTime.Now:yyyyMMddHHmmss}" : txnId;
        payment.Notes = notes;

        if (payment.Flat != null) { } // keep navigation simple
        await _db.SaveChangesAsync();

        return RedirectToAction(nameof(Index), new { month = payment.Month.Month, year = payment.Month.Year });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> MarkPending(int id)
    {
        var payment = await _db.RentPayments.FindAsync(id);
        if (payment == null) return NotFound();

        payment.Status = RentStatus.Pending;
        payment.PaidDate = null;
        await _db.SaveChangesAsync();
        return RedirectToAction(nameof(Index), new { month = payment.Month.Month, year = payment.Month.Year });
    }

    /// <summary>
    /// Removes a rent row — for a wrong entry, or for a flat that is no longer let.
    /// A still-occupied flat gets a fresh empty row the next time the month is opened,
    /// so this reads as "wipe this entry" rather than "never bill this flat again".
    /// </summary>
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var payment = await _db.RentPayments.FindAsync(id);
        if (payment == null) return NotFound();

        var month = payment.Month;
        _db.RentPayments.Remove(payment);
        await _db.SaveChangesAsync();
        return RedirectToAction(nameof(Index), new { month = month.Month, year = month.Year });
    }

    /// <summary>Printable rent receipt for one paid month.</summary>
    public async Task<IActionResult> Receipt(int id)
    {
        var payment = await _db.RentPayments
            .Include(r => r.Flat)
            .FirstOrDefaultAsync(r => r.Id == id);

        if (payment == null) return NotFound();
        return View(payment);
    }
}
