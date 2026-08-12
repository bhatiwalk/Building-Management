using System.ComponentModel.DataAnnotations;

namespace BuildingManagement.Models;

public class RentPayment
{
    public int Id { get; set; }

    public int FlatId { get; set; }
    public Flat? Flat { get; set; }

    [Required]
    [Display(Name = "Month")]
    public DateTime Month { get; set; } = new DateTime(DateTime.Today.Year, DateTime.Today.Month, 1);

    [Display(Name = "Rent Amount (₹)")]
    public decimal Amount { get; set; }

    [Display(Name = "Paid Date")]
    public DateTime? PaidDate { get; set; }

    [Display(Name = "Payment Method")]
    public string PaymentMethod { get; set; } = "Cash";

    [Display(Name = "Transaction / Receipt No.")]
    public string? TxnId { get; set; }

    public RentStatus Status { get; set; } = RentStatus.Pending;

    public string? Notes { get; set; }
}

public class ParkingSlot
{
    public int Id { get; set; }

    [Required]
    [Display(Name = "Slot No.")]
    public string SlotNumber { get; set; } = string.Empty;

    public string? Location { get; set; }

    [Display(Name = "Vehicle Number")]
    public string? VehicleNumber { get; set; }

    public string? OwnerName { get; set; }

    [Display(Name = "Flat No.")]
    public string? FlatNumber { get; set; }

    [Display(Name = "Allocated Date")]
    public DateTime? AllocatedDate { get; set; }

    [Display(Name = "Monthly Charge (₹)")]
    public decimal MonthlyCharge { get; set; }

    public bool IsOccupied { get; set; }
}

public class Visitor
{
    public int Id { get; set; }

    [Required]
    [Display(Name = "Visitor नाव")]
    public string Name { get; set; } = string.Empty;

    [Phone]
    public string? Phone { get; set; }

    [Display(Name = "Vehicle No.")]
    public string? VehicleNumber { get; set; }

    [Display(Name = "Flat नंबर")]
    public string? FlatNumber { get; set; }

    public string? Purpose { get; set; }

    [Display(Name = "Check-in")]
    public DateTime CheckIn { get; set; } = DateTime.Now;

    [Display(Name = "Check-out")]
    public DateTime? CheckOut { get; set; }

    public string? StaffName { get; set; }

    public bool IsInside { get; set; } = true;
}

public class Vendor
{
    public int Id { get; set; }

    [Required]
    public string Name { get; set; } = string.Empty;

    public string? Category { get; set; }

    [Phone]
    public string? Phone { get; set; }

    [Display(Name = "Contract Start")]
    public DateTime? ContractStart { get; set; }

    [Display(Name = "Contract End")]
    public DateTime? ContractEnd { get; set; }

    [Display(Name = "Contract Amount (₹)")]
    public decimal ContractAmount { get; set; }

    [Display(Name = "Description")]
    public string? Description { get; set; }

    public bool IsActive { get; set; } = true;
}