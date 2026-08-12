using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Staff")]
public class StaffPortalController : Controller
{
    private readonly ApplicationDbContext _db;

    public StaffPortalController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var complaints = await _db.Complaints.Where(c => c.Status != ComplaintStatus.Closed).ToListAsync();
        var visitors = await _db.Visitors.Where(v => v.IsInside).ToListAsync();
        ViewBag.OpenComplaints = complaints.Count(c => c.Status == ComplaintStatus.Open);
        ViewBag.InProgress = complaints.Count(c => c.Status == ComplaintStatus.InProgress);
        ViewBag.InsideVisitors = visitors.Count;
        ViewBag.Notices = await _db.Notices.OrderByDescending(n => n.IsPinned).ThenByDescending(n => n.PostedAt).Take(5).ToListAsync();
        ViewBag.TopComplaints = complaints.OrderByDescending(c => c.CreatedAt).Take(4).ToList();
        return View();
    }

    // Complaints (can view, update status, close; cannot delete)
    public async Task<IActionResult> Complaints()
    {
        var complaints = await _db.Complaints.OrderByDescending(c => c.CreatedAt).ToListAsync();
        ViewBag.Total = complaints.Count;
        ViewBag.Open = complaints.Count(c => c.Status == ComplaintStatus.Open);
        ViewBag.InProgress = complaints.Count(c => c.Status == ComplaintStatus.InProgress);
        ViewBag.Closed = complaints.Count(c => c.Status == ComplaintStatus.Closed);
        return View(complaints);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdateComplaint(int id, ComplaintStatus status)
    {
        var complaint = await _db.Complaints.FindAsync(id);
        if (complaint != null)
        {
            complaint.Status = status;
            if (status == ComplaintStatus.Closed)
            {
                complaint.ResolvedAt = DateTime.Now;
            }
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Complaints));
    }

    // Visitors (view, check-in, check-out)
    public async Task<IActionResult> Visitors()
    {
        var visitors = await _db.Visitors.OrderByDescending(v => v.CheckIn).ToListAsync();
        ViewBag.Inside = visitors.Count(v => v.IsInside);
        return View(visitors);
    }

    public IActionResult CreateVisitor() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CreateVisitor(Visitor visitor)
    {
        if (ModelState.IsValid)
        {
            visitor.CheckIn = DateTime.Now;
            visitor.IsInside = true;
            visitor.StaffName = User.Identity?.Name;
            _db.Visitors.Add(visitor);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Visitors));
        }
        return View(visitor);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> VisitorCheckOut(int id)
    {
        var visitor = await _db.Visitors.FindAsync(id);
        if (visitor != null)
        {
            visitor.CheckOut = DateTime.Now;
            visitor.IsInside = false;
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Visitors));
    }

    // Notices board (view only)
    public async Task<IActionResult> Notices()
    {
        var notices = await _db.Notices.OrderByDescending(n => n.IsPinned).ThenByDescending(n => n.PostedAt).ToListAsync();
        return View(notices);
    }
}