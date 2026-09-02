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

    public async Task<IActionResult> Edit(int? id)
    {
        if (id == null) return NotFound();
        var vendor = await _db.Vendors.FindAsync(id);
        if (vendor == null) return NotFound();
        return View(vendor);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(int id, Vendor input)
    {
        if (id != input.Id) return NotFound();
        if (!ModelState.IsValid) return View(input);

        var vendor = await _db.Vendors.FindAsync(id);
        if (vendor == null) return NotFound();

        vendor.Name = input.Name;
        vendor.Category = input.Category;
        vendor.Phone = input.Phone;
        vendor.ContractStart = input.ContractStart;
        vendor.ContractEnd = input.ContractEnd;
        vendor.ContractAmount = input.ContractAmount;
        vendor.Description = input.Description;
        vendor.IsActive = input.IsActive;

        await _db.SaveChangesAsync();
        return RedirectToAction(nameof(Index));
    }
}
