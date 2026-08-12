using System.ComponentModel.DataAnnotations;

namespace BuildingManagement.Models;

public class WaterTanker
{
    public int Id { get; set; }

    [Required]
    public DateTime Date { get; set; } = DateTime.Today;

    [Display(Name = "Supplier Name")]
    public string? SupplierName { get; set; }

    [Display(Name = "Driver Name")]
    public string? DriverName { get; set; }

    [Display(Name = "Tanker Size (Litres)")]
    public int TankerSize { get; set; } = 6000;

    [Display(Name = "Amount (₹)")]
    public decimal Amount { get; set; }

    [Display(Name = "Payment Status")]
    public PaymentStatus PaymentStatus { get; set; } = PaymentStatus.Pending;
}

public class MunicipalWaterBill
{
    public int Id { get; set; }

    [Required]
    [Display(Name = "Month")]
    public DateTime Month { get; set; } = DateTime.Today;

    public int Units { get; set; }

    [Display(Name = "Bill Amount (₹)")]
    public decimal Amount { get; set; }

    [Display(Name = "Due Date")]
    public DateTime? DueDate { get; set; }

    [Display(Name = "Status")]
    public PaymentStatus Status { get; set; } = PaymentStatus.Pending;
}