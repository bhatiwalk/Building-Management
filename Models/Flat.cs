using System.ComponentModel.DataAnnotations;

namespace BuildingManagement.Models;

public class Flat
{
    public int Id { get; set; }

    [Required]
    [Display(Name = "Flat No.")]
    public string FlatNumber { get; set; } = string.Empty;

    [Display(Name = "Flat Type")]
    public string FlatType { get; set; } = "2 BHK";

    [Display(Name = "Tenant Name")]
    public string? TenantName { get; set; }

    [Phone]
    public string? Phone { get; set; }

    [Display(Name = "Aadhar / ID")]
    public string? AadharNumber { get; set; }

    [Display(Name = "Emergency Contact")]
    public string? EmergencyContact { get; set; }

    [Display(Name = "Monthly Rent (₹)")]
    public decimal MonthlyRent { get; set; }

    [Display(Name = "Security Deposit (₹)")]
    public decimal SecurityDeposit { get; set; }

    [Display(Name = "Check-in Date")]
    public DateTime? CheckInDate { get; set; }

    [Display(Name = "Lease End Date")]
    public DateTime? LeaseEndDate { get; set; }

    [Display(Name = "Members / Family")]
    public string? Members { get; set; }

    public string? Notes { get; set; }

    public FlatStatus Status { get; set; } = FlatStatus.Vacant;
}