using BuildingManagement.Models;

namespace BuildingManagement.Models.ViewModels;

public class DashboardViewModel
{
    public int TotalFlats { get; set; }
    public int OccupiedFlats { get; set; }
    public int VacantFlats { get; set; }
    public decimal TotalRentCollected { get; set; }
    public decimal OverdueRent { get; set; }
    public int OverdueCount { get; set; }
    public int StaffCount { get; set; }
    public decimal WaterExpense { get; set; }
    public int TankerCount { get; set; }
    public int OpenComplaints { get; set; }
    public int InProgressComplaints { get; set; }
    public decimal TotalDeposit { get; set; }
    public decimal NetIncome { get; set; }
    public List<Flat> Flats { get; set; } = new();
    public List<Complaint> RecentComplaints { get; set; } = new();
    public int FlatsPaidCount { get; set; }
    public int FlatsUnpaidCount { get; set; }
    public DateTime CurrentMonth { get; set; } = DateTime.Today;
}