using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class VendorsController : Controller
{
    private readonly ApplicationDbContext _db;

    public VendorsController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var vendors = await _db.Vendors.OrderBy(v => v.IsActive).ThenBy(v => v.Name).ToListAsync();
        ViewBag.Total = vendors.Count;
        ViewBag.Active = vendors.Count(v => v.IsActive);
        ViewBag.ContractValue = vendors.Sum(v => v.ContractAmount);
        return View(vendors);
    }

    public IActionResult Create() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(Vendor vendor)
    {
        if (ModelState.IsValid)
        {
            _db.Vendors.Add(vendor);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(vendor);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ToggleActive(int id)
    {
        var vendor = await _db.Vendors.FindAsync(id);
        if (vendor != null)
        {
            vendor.IsActive = !vendor.IsActive;
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var vendor = await _db.Vendors.FindAsync(id);
        if (vendor != null)
        {
            _db.Vendors.Remove(vendor);
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }
}
