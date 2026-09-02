using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class ComplaintsController : Controller
{
    private readonly ApplicationDbContext _db;

    public ComplaintsController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var complaints = await _db.Complaints.OrderByDescending(c => c.CreatedAt).ToListAsync();
        ViewBag.Total = complaints.Count;
        ViewBag.Open = complaints.Count(c => c.Status == ComplaintStatus.Open);
        ViewBag.InProgress = complaints.Count(c => c.Status == ComplaintStatus.InProgress);
        ViewBag.Closed = complaints.Count(c => c.Status == ComplaintStatus.Closed);
        return View(complaints);
    }

    public IActionResult Create() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(Complaint complaint)
    {
        if (ModelState.IsValid)
        {
            complaint.CreatedAt = DateTime.Now;
            _db.Complaints.Add(complaint);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(complaint);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> UpdateStatus(int id, ComplaintStatus status)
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
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var complaint = await _db.Complaints.FindAsync(id);
        if (complaint != null)
        {
            _db.Complaints.Remove(complaint);
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }

    public async Task<IActionResult> Edit(int? id)
    {
        if (id == null) return NotFound();
        var complaint = await _db.Complaints.FindAsync(id);
        if (complaint == null) return NotFound();
        return View(complaint);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(int id, Complaint input)
    {
        if (id != input.Id) return NotFound();
        if (!ModelState.IsValid) return View(input);

        var complaint = await _db.Complaints.FindAsync(id);
        if (complaint == null) return NotFound();

        complaint.FlatNumber = input.FlatNumber;
        complaint.TenantName = input.TenantName;
        complaint.Category = input.Category;
        complaint.Priority = input.Priority;
        complaint.Description = input.Description;
        complaint.AssignedTo = input.AssignedTo;
        complaint.Status = input.Status;
        // CreatedAt is set once at registration and never edited.
        complaint.ResolvedAt = input.Status == ComplaintStatus.Closed
            ? complaint.ResolvedAt ?? DateTime.Now
            : null;

        await _db.SaveChangesAsync();
        return RedirectToAction(nameof(Index));
    }
}
