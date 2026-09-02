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

    public async Task<IActionResult> Edit(int? id)
    {
        if (id == null) return NotFound();
        var notice = await _db.Notices.FindAsync(id);
        if (notice == null) return NotFound();
        return View(notice);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(int id, Notice input)
    {
        if (id != input.Id) return NotFound();
        if (!ModelState.IsValid) return View(input);

        var notice = await _db.Notices.FindAsync(id);
        if (notice == null) return NotFound();

        // PostedAt keeps the original publish date.
        notice.Title = input.Title;
        notice.Content = input.Content;
        notice.IsPinned = input.IsPinned;

        await _db.SaveChangesAsync();
        return RedirectToAction(nameof(Index));
    }
}
