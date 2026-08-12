using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class ParkingController : Controller
{
    private readonly ApplicationDbContext _db;

    public ParkingController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var slots = await _db.ParkingSlots.OrderBy(s => s.SlotNumber).ToListAsync();
        ViewBag.Total = slots.Count;
        ViewBag.Occupied = slots.Count(s => s.IsOccupied);
        ViewBag.Available = slots.Count(s => !s.IsOccupied);
        ViewBag.MonthlyIncome = slots.Where(s => s.IsOccupied).Sum(s => s.MonthlyCharge);
        return View(slots);
    }

    public IActionResult Create() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(ParkingSlot slot)
    {
        if (ModelState.IsValid)
        {
            slot.IsOccupied = !string.IsNullOrWhiteSpace(slot.VehicleNumber);
            _db.ParkingSlots.Add(slot);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(slot);
    }

    public async Task<IActionResult> Edit(int? id)
    {
        if (id == null) return NotFound();
        var slot = await _db.ParkingSlots.FindAsync(id);
        if (slot == null) return NotFound();
        return View(slot);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(int id, ParkingSlot slot)
    {
        if (id != slot.Id) return NotFound();
        if (ModelState.IsValid)
        {
            slot.IsOccupied = !string.IsNullOrWhiteSpace(slot.VehicleNumber);
            _db.Update(slot);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(slot);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var slot = await _db.ParkingSlots.FindAsync(id);
        if (slot != null)
        {
            _db.ParkingSlots.Remove(slot);
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Release(int id)
    {
        var slot = await _db.ParkingSlots.FindAsync(id);
        if (slot != null)
        {
            slot.VehicleNumber = null;
            slot.OwnerName = null;
            slot.FlatNumber = null;
            slot.AllocatedDate = null;
            slot.IsOccupied = false;
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }
}
