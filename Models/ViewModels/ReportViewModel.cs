namespace BuildingManagement.Models.ViewModels;

public class ReportViewModel
{
    public DateTime Month { get; set; }
    public decimal RentIncome { get; set; }
    public decimal DepositIncome { get; set; }
    public decimal TotalIncome { get; set; }
    public decimal StaffSalary { get; set; }
    public decimal WaterExpense { get; set; }
    public decimal ElectricityExpense { get; set; }
    public decimal MaintenanceExpense { get; set; }
    public decimal CleaningExpense { get; set; }
    public decimal OtherExpense { get; set; }
    public decimal TotalExpense { get; set; }
    public decimal NetProfit => TotalIncome - TotalExpense;
    public decimal OverdueRent { get; set; }
    public decimal PendingTanker { get; set; }
    public decimal PendingSalary { get; set; }
}

public class NoticeViewModel
{
    public int Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public DateTime PostedAt { get; set; }
    public bool IsPinned { get; set; }
}