using BuildingManagement.Data;
using BuildingManagement.Models;
using BuildingManagement.Models.ViewModels;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Tenant")]
public class TenantPortalController : Controller
{
    private readonly ApplicationDbContext _db;
    private readonly UserManager<ApplicationUser> _userManager;

    public TenantPortalController(ApplicationDbContext db, UserManager<ApplicationUser> userManager)
    {
        _db = db;
        _userManager = userManager;
    }

    private async Task<string?> GetMyFlatNumber()
    {
        var user = await _userManager.GetUserAsync(User);
        return user?.FlatNumber;
    }

    public async Task<IActionResult> Index()
    {
        var flatNumber = await GetMyFlatNumber();
        var myFlat = await _db.Flats.FirstOrDefaultAsync(f => f.FlatNumber == flatNumber);
        if (myFlat == null)
        {
            return View(new TenantDashboardViewModel { FlatNotFound = true });
        }

        var myPayments = await _db.RentPayments
            .Where(r => r.FlatId == myFlat.Id)
            .OrderByDescending(r => r.Month)
            .ToListAsync();
        var myComplaints = await _db.Complaints
            .Where(c => c.FlatNumber == flatNumber)
            .OrderByDescending(c => c.CreatedAt)
            .ToListAsync();

        var vm = new TenantDashboardViewModel
        {
            FlatNotFound = false,
            MyFlat = myFlat,
            RentStatus = myPayments.FirstOrDefault(),
            PaidMonths = myPayments.Count(p => p.Status == RentStatus.Paid),
            TotalDue = myPayments.Where(p => p.Status != RentStatus.Paid).Sum(p => p.Amount),
            MyComplaints = myComplaints,
            OpenComplaints = myComplaints.Count(c => c.Status != ComplaintStatus.Closed),
            Notices = await _db.Notices.OrderByDescending(n => n.IsPinned).ThenByDescending(n => n.PostedAt).Take(5).ToListAsync()
        };
        return View(vm);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> PayMyRent(string paymentMethod, DateTime? paidDate, string? txnId)
    {
        var flatNumber = await GetMyFlatNumber();
        var myFlat = await _db.Flats.FirstOrDefaultAsync(f => f.FlatNumber == flatNumber);
        if (myFlat == null) return NotFound();

        var month = new DateTime(DateTime.Today.Year, DateTime.Today.Month, 1);
        var payment = await _db.RentPayments
            .FirstOrDefaultAsync(r => r.FlatId == myFlat.Id && r.Month == month);

        if (payment == null)
        {
            payment = new RentPayment
            {
                FlatId = myFlat.Id,
                Month = month,
                Amount = myFlat.MonthlyRent
            };
            _db.RentPayments.Add(payment);
        }

        payment.Status = RentStatus.Paid;
        payment.PaymentMethod = string.IsNullOrWhiteSpace(paymentMethod) ? "UPI" : paymentMethod;
        payment.PaidDate = paidDate ?? DateTime.Today;
        payment.TxnId = string.IsNullOrWhiteSpace(txnId) ? $"TEN-{DateTime.Now:yyyyMMddHHmmss}" : txnId;

        await _db.SaveChangesAsync();
        return RedirectToAction(nameof(Index));
    }

    /// <summary>
    /// Printable receipt for one of my own rent months. The flat check is what keeps
    /// a tenant from reading someone else's receipt by guessing the id.
    /// </summary>
    public async Task<IActionResult> Receipt(int id)
    {
        var flatNumber = await GetMyFlatNumber();
        if (string.IsNullOrWhiteSpace(flatNumber)) return NotFound();

        var payment = await _db.RentPayments
            .Include(r => r.Flat)
            .FirstOrDefaultAsync(r => r.Id == id);

        if (payment?.Flat == null || payment.Flat.FlatNumber != flatNumber)
        {
            return NotFound();
        }

        // The tenant goes back to their own dashboard, not to the Admin rent list.
        ViewData["BackUrl"] = "/TenantPortal";
        return View("~/Views/Rent/Receipt.cshtml", payment);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> NewComplaint(string category, ComplaintPriority priority, string description)
    {
        if (string.IsNullOrWhiteSpace(description))
        {
            ModelState.AddModelError(string.Empty, "तक्रार विवरण आवश्यक आहे.");
            return RedirectToAction(nameof(Index));
        }

        var flatNumber = await GetMyFlatNumber();
        _db.Complaints.Add(new Complaint
        {
            FlatNumber = flatNumber ?? "—",
            TenantName = _userManager.GetUserAsync(User).Result?.FullName,
            Category = string.IsNullOrWhiteSpace(category) ? "Other" : category,
            Priority = priority,
            Description = description,
            Status = ComplaintStatus.Open,
            CreatedAt = DateTime.Now
        });
        await _db.SaveChangesAsync();
        return RedirectToAction(nameof(Index));
    }
}