using BuildingManagement.Data;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

[Authorize(Roles = "Admin")]
public class ExpensesController : Controller
{
    private readonly ApplicationDbContext _db;

    public ExpensesController(ApplicationDbContext db)
    {
        _db = db;
    }

    public async Task<IActionResult> Index(int? month, int? year)
    {
        var target = new DateTime(year ?? DateTime.Today.Year, month ?? DateTime.Today.Month, 1);
        var expenses = await _db.Expenses
            .Where(e => e.Date >= target && e.Date < target.AddMonths(1))
            .OrderByDescending(e => e.Date)
            .ToListAsync();
        ViewBag.Month = target;
        ViewBag.Total = expenses.Sum(e => e.Amount);
        ViewBag.Grouped = expenses.GroupBy(e => e.Category).ToDictionary(g => g.Key, g => g.Sum(x => x.Amount));
        return View(expenses);
    }

    public IActionResult Create() => View();

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(Expense expense)
    {
        if (ModelState.IsValid)
        {
            _db.Expenses.Add(expense);
            await _db.SaveChangesAsync();
            return RedirectToAction(nameof(Index));
        }
        return View(expense);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ToggleBill(int id)
    {
        var expense = await _db.Expenses.FindAsync(id);
        if (expense != null)
        {
            expense.HasBill = !expense.HasBill;
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(int id)
    {
        var expense = await _db.Expenses.FindAsync(id);
        if (expense != null)
        {
            _db.Expenses.Remove(expense);
            await _db.SaveChangesAsync();
        }
        return RedirectToAction(nameof(Index));
    }

    public async Task<IActionResult> Edit(int? id)
    {
        if (id == null) return NotFound();
        var expense = await _db.Expenses.FindAsync(id);
        if (expense == null) return NotFound();
        return View(expense);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(int id, Expense input)
    {
        if (id != input.Id) return NotFound();
        if (!ModelState.IsValid) return View(input);

        var expense = await _db.Expenses.FindAsync(id);
        if (expense == null) return NotFound();

        expense.Date = input.Date;
        expense.Category = input.Category;
        expense.Description = input.Description;
        expense.Amount = input.Amount;
        expense.HasBill = input.HasBill;
        expense.Notes = input.Notes;

        await _db.SaveChangesAsync();
        return RedirectToAction(nameof(Index));
    }
}
