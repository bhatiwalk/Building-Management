using Microsoft.AspNetCore.Identity;

namespace BuildingManagement.Models;

public class ApplicationUser : IdentityUser
{
    public string? FullName { get; set; }

    // For Tenant role: which flat this user belongs to ("101", "102", ...)
    public string? FlatNumber { get; set; }

    // For Staff role: role description (Watchman, Sweeper, ...)
    public string? StaffRole { get; set; }
}