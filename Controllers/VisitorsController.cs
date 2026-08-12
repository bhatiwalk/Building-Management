using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class VisitorsController : Controller
{
    private readonly ApplicationDbContext _db;

    public VisitorsController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var visitors = await _db.Visitors.OrderByDescending(v => v.CheckIn).ToListAsync();
        ViewBag.Total = visitors.Count;
        ViewBag.Inside = visitors.Count(v => v.IsInside);
        return View(visitors);
    }

    public IActionResult Create() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(Visitor visitor)
    {
        if (ModelState.IsValid)
        {
            visitor.CheckIn = DateTime.Now;
            visitor.IsInside = true;
            _db.Visitors.Add(visitor);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(visitor);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> CheckOut(int id)
    {
        var visitor = await _db.Visitors.FindAsync(id);
        if (visitor != null)
        {
            visitor.CheckOut = DateTime.Now;
            visitor.IsInside = false;
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var visitor = await _db.Visitors.FindAsync(id);
        if (visitor != null)
        {
            _db.Visitors.Remove(visitor);
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }
}
