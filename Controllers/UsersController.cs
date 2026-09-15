using BuildingManagement.Data;
using BuildingManagement.Models;
using BuildingManagement.Models.ViewModels;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace BuildingManagement.Controllers;

/// <summary>
/// Users &amp; Access — Admin creates / edits / blocks the logins that tenants and staff use.
/// </summary>
[Authorize(Roles = "Admin")]
public class UsersController : Controller
{
    public static readonly string[] Roles = { "Admin", "Staff", "Tenant" };

    private readonly UserManager<ApplicationUser> _userManager;
    private readonly RoleManager<IdentityRole> _roleManager;
    private readonly ApplicationDbContext _db;

    public UsersController(
        UserManager<ApplicationUser> userManager,
        RoleManager<IdentityRole> roleManager,
        ApplicationDbContext db)
    {
        _userManager = userManager;
        _roleManager = roleManager;
        _db = db;
    }

    public async Task<IActionResult> Index()
    {
        var users = await _userManager.Users.OrderBy(u => u.Email).ToListAsync();
        var model = new UsersIndexViewModel();

        foreach (var user in users)
        {
            model.Users.Add(new UserListItem
            {
                Id = user.Id,
                Email = user.Email ?? user.UserName ?? string.Empty,
                FullName = user.FullName,
                Role = (await _userManager.GetRolesAsync(user)).FirstOrDefault() ?? string.Empty,
                FlatNumber = user.FlatNumber,
                StaffRole = user.StaffRole,
                Phone = user.PhoneNumber,
                IsLockedOut = IsBlocked(user)
            });
        }

        return View(model);
    }

    public async Task<IActionResult> Create()
    {
        await PopulateListsAsync();
        return View(new CreateUserViewModel());
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Create(CreateUserViewModel model)
    {
        ValidateRoleFields(model.Role, model.FlatNumber);

        if (!ModelState.IsValid)
        {
            await PopulateListsAsync();
            return View(model);
        }

        if (await _userManager.FindByEmailAsync(model.Email) != null)
        {
            ModelState.AddModelError(nameof(model.Email), "This email already has a login.");
            await PopulateListsAsync();
            return View(model);
        }

        var user = new ApplicationUser
        {
            UserName = model.Email,
            Email = model.Email,
            EmailConfirmed = true,
            FullName = model.FullName,
            PhoneNumber = model.Phone,
            FlatNumber = model.Role == "Tenant" ? model.FlatNumber : null,
            StaffRole = model.Role == "Staff" ? model.StaffRole : null
        };

        var result = await _userManager.CreateAsync(user, model.Password);
        if (!result.Succeeded)
        {
            AddErrors(result);
            await PopulateListsAsync();
            return View(model);
        }

        await EnsureRoleExistsAsync(model.Role);
        await _userManager.AddToRoleAsync(user, model.Role);

        TempData["Success"] = $"Login created for {model.Email}.";
        return RedirectToAction(nameof(Index));
    }

    public async Task<IActionResult> Edit(string? id)
    {
        if (string.IsNullOrEmpty(id)) return NotFound();

        var user = await _userManager.FindByIdAsync(id);
        if (user == null) return NotFound();

        await PopulateListsAsync();
        return View(new EditUserViewModel
        {
            Id = user.Id,
            Email = user.Email ?? user.UserName ?? string.Empty,
            FullName = user.FullName,
            Phone = user.PhoneNumber,
            Role = (await _userManager.GetRolesAsync(user)).FirstOrDefault() ?? "Tenant",
            FlatNumber = user.FlatNumber,
            StaffRole = user.StaffRole,
            IsLockedOut = IsBlocked(user)
        });
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Edit(string id, EditUserViewModel model)
    {
        if (id != model.Id) return NotFound();

        var user = await _userManager.FindByIdAsync(id);
        if (user == null) return NotFound();

        ValidateRoleFields(model.Role, model.FlatNumber);

        var currentRole = (await _userManager.GetRolesAsync(user)).FirstOrDefault();
        if (currentRole == "Admin" && model.Role != "Admin" && await CountAdminsAsync() <= 1)
        {
            ModelState.AddModelError(string.Empty, "This is the last Admin — the role cannot be changed.");
        }

        if (!ModelState.IsValid)
        {
            await PopulateListsAsync();
            return View(model);
        }

        var existing = await _userManager.FindByEmailAsync(model.Email);
        if (existing != null && existing.Id != user.Id)
        {
            ModelState.AddModelError(nameof(model.Email), "This email already has a login.");
            await PopulateListsAsync();
            return View(model);
        }

        user.Email = model.Email;
        user.UserName = model.Email;
        user.FullName = model.FullName;
        user.PhoneNumber = model.Phone;
        user.FlatNumber = model.Role == "Tenant" ? model.FlatNumber : null;
        user.StaffRole = model.Role == "Staff" ? model.StaffRole : null;

        var update = await _userManager.UpdateAsync(user);
        if (!update.Succeeded)
        {
            AddErrors(update);
            await PopulateListsAsync();
            return View(model);
        }

        if (currentRole != model.Role)
        {
            if (!string.IsNullOrEmpty(currentRole))
            {
                await _userManager.RemoveFromRoleAsync(user, currentRole);
            }
            await EnsureRoleExistsAsync(model.Role);
            await _userManager.AddToRoleAsync(user, model.Role);
        }

        if (!string.IsNullOrWhiteSpace(model.NewPassword))
        {
            // Swap the hash directly — a reset token would need the token providers
            // this app does not register (there is no email flow to send one).
            // Keep the old hash so a rejected password never leaves the user locked out.
            var previousHash = user.PasswordHash;
            await _userManager.RemovePasswordAsync(user);
            var reset = await _userManager.AddPasswordAsync(user, model.NewPassword);
            if (!reset.Succeeded)
            {
                user.PasswordHash = previousHash;
                await _userManager.UpdateAsync(user);
                AddErrors(reset);
                await PopulateListsAsync();
                return View(model);
            }
        }

        TempData["Success"] = $"{model.Email} updated.";
        return RedirectToAction(nameof(Index));
    }

    /// <summary>Block / unblock a login without deleting it.</summary>
    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> ToggleActive(string id)
    {
        var user = await _userManager.FindByIdAsync(id);
        if (user == null) return NotFound();

        if (user.Id == _userManager.GetUserId(User))
        {
            TempData["Error"] = "You cannot block your own login.";
            return RedirectToAction(nameof(Index));
        }

        if (IsBlocked(user))
        {
            await _userManager.SetLockoutEndDateAsync(user, null);
            TempData["Success"] = $"{user.Email} can log in again.";
        }
        else
        {
            if (await _userManager.IsInRoleAsync(user, "Admin") && await CountAdminsAsync() <= 1)
            {
                TempData["Error"] = "This is the last Admin — it cannot be blocked.";
                return RedirectToAction(nameof(Index));
            }

            await _userManager.SetLockoutEnabledAsync(user, true);
            await _userManager.SetLockoutEndDateAsync(user, DateTimeOffset.MaxValue);
            TempData["Success"] = $"{user.Email} is blocked.";
        }

        return RedirectToAction(nameof(Index));
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Delete(string id)
    {
        var user = await _userManager.FindByIdAsync(id);
        if (user == null) return NotFound();

        if (user.Id == _userManager.GetUserId(User))
        {
            TempData["Error"] = "You cannot delete your own login.";
            return RedirectToAction(nameof(Index));
        }

        if (await _userManager.IsInRoleAsync(user, "Admin") && await CountAdminsAsync() <= 1)
        {
            TempData["Error"] = "This is the last Admin — it cannot be deleted.";
            return RedirectToAction(nameof(Index));
        }

        var result = await _userManager.DeleteAsync(user);
        if (result.Succeeded)
        {
            TempData["Success"] = $"{user.Email} deleted.";
        }
        else
        {
            TempData["Error"] = string.Join(" ", result.Errors.Select(e => e.Description));
        }

        return RedirectToAction(nameof(Index));
    }

    private static bool IsBlocked(ApplicationUser user) =>
        user.LockoutEnd.HasValue && user.LockoutEnd.Value > DateTimeOffset.UtcNow;

    private async Task<int> CountAdminsAsync() =>
        (await _userManager.GetUsersInRoleAsync("Admin")).Count;

    private async Task EnsureRoleExistsAsync(string role)
    {
        if (!await _roleManager.RoleExistsAsync(role))
        {
            await _roleManager.CreateAsync(new IdentityRole(role));
        }
    }

    private void ValidateRoleFields(string role, string? flatNumber)
    {
        if (!Roles.Contains(role))
        {
            ModelState.AddModelError("Role", "Pick a valid role.");
            return;
        }

        if (role == "Tenant" && string.IsNullOrWhiteSpace(flatNumber))
        {
            ModelState.AddModelError("FlatNumber", "A Tenant login needs a flat.");
        }
    }

    private async Task PopulateListsAsync()
    {
        ViewBag.Flats = await _db.Flats.OrderBy(f => f.FlatNumber).Select(f => f.FlatNumber).ToListAsync();
        ViewBag.Roles = Roles;
    }

    private void AddErrors(IdentityResult result)
    {
        foreach (var error in result.Errors)
        {
            ModelState.AddModelError(string.Empty, error.Description);
        }
    }
}
