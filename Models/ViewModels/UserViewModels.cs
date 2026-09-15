using System.ComponentModel.DataAnnotations;

namespace BuildingManagement.Models.ViewModels;

/// <summary>One row on the Users &amp; Access list.</summary>
public class UserListItem
{
    public string Id { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? FullName { get; set; }
    public string Role { get; set; } = string.Empty;
    public string? FlatNumber { get; set; }
    public string? StaffRole { get; set; }
    public string? Phone { get; set; }
    public bool IsLockedOut { get; set; }
}

public class UsersIndexViewModel
{
    public List<UserListItem> Users { get; set; } = new();
    public int AdminCount => Users.Count(u => u.Role == "Admin");
    public int StaffCount => Users.Count(u => u.Role == "Staff");
    public int TenantCount => Users.Count(u => u.Role == "Tenant");
    public int BlockedCount => Users.Count(u => u.IsLockedOut);
}

public class CreateUserViewModel
{
    [Required]
    [EmailAddress]
    [Display(Name = "Email")]
    public string Email { get; set; } = string.Empty;

    [Display(Name = "Full Name")]
    public string? FullName { get; set; }

    [Phone]
    [Display(Name = "Phone")]
    public string? Phone { get; set; }

    [Required]
    [Display(Name = "Role")]
    public string Role { get; set; } = "Tenant";

    [Display(Name = "Flat No.")]
    public string? FlatNumber { get; set; }

    [Display(Name = "Staff Role")]
    public string? StaffRole { get; set; }

    [Required]
    [DataType(DataType.Password)]
    [Display(Name = "Password")]
    public string Password { get; set; } = string.Empty;

    [DataType(DataType.Password)]
    [Display(Name = "Confirm Password")]
    [Compare(nameof(Password), ErrorMessage = "Password and confirmation do not match.")]
    public string ConfirmPassword { get; set; } = string.Empty;
}

public class EditUserViewModel
{
    [Required]
    public string Id { get; set; } = string.Empty;

    [Required]
    [EmailAddress]
    [Display(Name = "Email")]
    public string Email { get; set; } = string.Empty;

    [Display(Name = "Full Name")]
    public string? FullName { get; set; }

    [Phone]
    [Display(Name = "Phone")]
    public string? Phone { get; set; }

    [Required]
    [Display(Name = "Role")]
    public string Role { get; set; } = "Tenant";

    [Display(Name = "Flat No.")]
    public string? FlatNumber { get; set; }

    [Display(Name = "Staff Role")]
    public string? StaffRole { get; set; }

    public bool IsLockedOut { get; set; }

    /// <summary>Optional — filled in only when the admin wants to reset the password.</summary>
    [DataType(DataType.Password)]
    [Display(Name = "New Password")]
    public string? NewPassword { get; set; }

    [DataType(DataType.Password)]
    [Display(Name = "Confirm New Password")]
    [Compare(nameof(NewPassword), ErrorMessage = "Password and confirmation do not match.")]
    public string? ConfirmNewPassword { get; set; }
}
