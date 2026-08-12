using System.ComponentModel.DataAnnotations;

namespace BuildingManagement.Models;

public class Staff
{
    public int Id { get; set; }

    [Required]
    public string Name { get; set; } = string.Empty;

    [Display(Name = "Role / Kam")]
    public string Role { get; set; } = string.Empty;

    [Phone]
    public string? Phone { get; set; }

    [Display(Name = "Aadhar")]
    public string? AadharNumber { get; set; }

    [Display(Name = "Monthly Salary (₹)")]
    public decimal MonthlySalary { get; set; }

    [Display(Name = "Employment Type")]
    public EmploymentType EmploymentType { get; set; } = EmploymentType.FullTime;

    [Display(Name = "Join Date")]
    public DateTime JoinDate { get; set; } = DateTime.Today;

    public string? Address { get; set; }
}