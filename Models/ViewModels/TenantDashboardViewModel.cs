using BuildingManagement.Models;

namespace BuildingManagement.Models.ViewModels;

public class TenantDashboardViewModel
{
    public bool FlatNotFound { get; set; }
    public Flat? MyFlat { get; set; }
    public RentPayment? RentStatus { get; set; }
    public int PaidMonths { get; set; }
    public decimal TotalDue { get; set; }
    public List<Complaint> MyComplaints { get; set; } = new();
    public int OpenComplaints { get; set; }
    public List<Notice> Notices { get; set; } = new();
}