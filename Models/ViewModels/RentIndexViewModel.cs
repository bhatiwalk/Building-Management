using BuildingManagement.Models;

namespace BuildingManagement.Models.ViewModels;

public class RentIndexViewModel
{
    public DateTime Month { get; set; }
    public List<Flat> Flats { get; set; } = new();
    public List<RentPayment> Payments { get; set; } = new();

    public decimal Collected => Payments.Where(p => p.Status == RentStatus.Paid).Sum(p => p.Amount);
    public decimal Pending => Payments.Where(p => p.Status == RentStatus.Pending).Sum(p => p.Amount);
    public decimal Overdue => Payments.Where(p => p.Status == RentStatus.Overdue).Sum(p => p.Amount);
    public int OccupiedCount => Flats.Count(f => f.Status != FlatStatus.Vacant);
    public int PaidCount => Payments.Count(p => p.Status == RentStatus.Paid);
}