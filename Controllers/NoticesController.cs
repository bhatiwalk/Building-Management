using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class NoticesController : Controller
{
    private readonly ApplicationDbContext _db;

    public NoticesController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var notices = await _db.Notices.OrderByDescending(n => n.IsPinned).ThenByDescending(n => n.PostedAt).ToListAsync();
        return View(notices);
    }

    public IActionResult Create() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(Notice notice)
    {
        if (ModelState.IsValid)
        {
            _db.Notices.Add(notice);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(notice);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> TogglePin(int id)
    {
        var notice = await _db.Notices.FindAsync(id);
        if (notice != null)
        {
            notice.IsPinned = !notice.IsPinned;
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var notice = await _db.Notices.FindAsync(id);
        if (notice != null)
        {
            _db.Notices.Remove(notice);
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }
}
