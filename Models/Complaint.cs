using System.ComponentModel.DataAnnotations;

namespace BuildingManagement.Models;

public class Complaint
{
    public int Id { get; set; }

    [Required]
    [Display(Name = "Flat No.")]
    public string FlatNumber { get; set; } = string.Empty;

    [Display(Name = "Tenant Name")]
    public string? TenantName { get; set; }

    public string Category { get; set; } = "Other";

    public ComplaintPriority Priority { get; set; } = ComplaintPriority.Medium;

    [Required]
    public string Description { get; set; } = string.Empty;

    public ComplaintStatus Status { get; set; } = ComplaintStatus.Open;

    [Display(Name = "Reported Date")]
    public DateTime CreatedAt { get; set; } = DateTime.Now;

    [Display(Name = "Resolved Date")]
    public DateTime? ResolvedAt { get; set; }

    [Display(Name = "Assigned To")]
    public string? AssignedTo { get; set; }
}

public class Expense
{
    public int Id { get; set; }

    [Required]
    public DateTime Date { get; set; } = DateTime.Today;

    public ExpenseCategory Category { get; set; } = ExpenseCategory.Other;

    [Required]
    public string Description { get; set; } = string.Empty;

    [Display(Name = "Amount (₹)")]
    public decimal Amount { get; set; }

    [Display(Name = "Bill Ahe?")]
    public bool HasBill { get; set; }

    public string? Notes { get; set; }

    /// <summary>
    /// Set when this expense was booked automatically from a water tanker, so the
    /// pair stays in step: marking the tanker unpaid removes the expense again and
    /// editing the tanker keeps the amount right, instead of piling up duplicates.
    /// </summary>
    public int? WaterTankerId { get; set; }
}