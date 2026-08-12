using System.ComponentModel.DataAnnotations;

namespace BuildingManagement.Models;

public class SalarySheet
{
    public int Id { get; set; }

    public int StaffId { get; set; }
    public Staff? Staff { get; set; }

    [Required]
    [Display(Name = "Month")]
    public DateTime Month { get; set; } = DateTime.Today;

    [Display(Name = "Basic Salary (₹)")]
    public decimal BasicSalary { get; set; }

    [Display(Name = "Deductions (₹)")]
    public decimal Deductions { get; set; }

    [Display(Name = "Net Pay (₹)")]
    public decimal NetPay { get; set; }

    [Display(Name = "Date Paid")]
    public DateTime? DatePaid { get; set; }

    [Display(Name = "Status")]
    public PaymentStatus Status { get; set; } = PaymentStatus.Pending;

    public string? Notes { get; set; }
}

public class Notice
{
    public int Id { get; set; }

    [Required]
    public string Title { get; set; } = string.Empty;

    [Required]
    public string Content { get; set; } = string.Empty;

    [Display(Name = "Date")]
    public DateTime PostedAt { get; set; } = DateTime.Now;

    public bool IsPinned { get; set; }
}