using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class FlatsController : Controller
{
    private readonly ApplicationDbContext _db;

    public FlatsController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var flats = await _db.Flats.OrderBy(f => f.FlatNumber).ToListAsync();
        ViewBag.Total = flats.Count;
        ViewBag.Occupied = flats.Count(f => f.Status != FlatStatus.Vacant);
        ViewBag.Vacant = flats.Count(f => f.Status == FlatStatus.Vacant);
        ViewBag.MonthlyIncome = flats.Sum(f => f.MonthlyRent);
        return View(flats);
    }

    public IActionResult Create() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(Flat flat)
    {
        if (ModelState.IsValid)
        {
            _db.Flats.Add(flat);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(flat);
    }

    public async Task<IActionResult> Edit(int? id)
    {
        if (id == null) return NotFound();
        var flat = await _db.Flats.FindAsync(id);
        if (flat == null) return NotFound();
        return View(flat);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(int id, Flat flat)
    {
        if (id != flat.Id) return NotFound();
        if (ModelState.IsValid)
        {
            _db.Update(flat);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(flat);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var flat = await _db.Flats.FindAsync(id);
        if (flat != null)
        {
            _db.Flats.Remove(flat);
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }
}
