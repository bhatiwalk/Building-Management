using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class StaffController : Controller
{
    private readonly ApplicationDbContext _db;

    public StaffController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var staff = await _db.Staff.OrderBy(s => s.Id).ToListAsync();
        return View(staff);
    }

    public IActionResult Create() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(Staff staff)
    {
        if (ModelState.IsValid)
        {
            _db.Staff.Add(staff);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(staff);
    }

    public async Task<IActionResult> Edit(int? id)
    {
        if (id == null) return NotFound();
        var staff = await _db.Staff.FindAsync(id);
        if (staff == null) return NotFound();
        return View(staff);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(int id, Staff staff)
    {
        if (id != staff.Id) return NotFound();
        if (ModelState.IsValid)
        {
            _db.Update(staff);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(staff);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var staff = await _db.Staff.FindAsync(id);
        if (staff != null)
        {
            _db.Staff.Remove(staff);
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }
}
