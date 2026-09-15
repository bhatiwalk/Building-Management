using BuildingManagement.Controllers;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace BuildingManagement.Tests;

/// <summary>Regression cover for the money- and state-changing actions that were already shipped.</summary>
public class ExistingBehaviourTests
{
    [Fact]
    public async Task Rent_MarkPaid_records_the_payment_and_generates_a_receipt_number()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "A-101", MonthlyRent = 12000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();
        db.Context.RentPayments.Add(new RentPayment
        {
            FlatId = 1,
            Month = new DateTime(2026, 7, 1),
            Amount = 12000m,
            Status = RentStatus.Pending
        });
        await db.Context.SaveChangesAsync();

        var controller = new RentController(db.Context);
        var result = await controller.MarkPaid(1, "UPI", new DateTime(2026, 7, 3), null, "paid at office");

        var redirect = Assert.IsType<RedirectToActionResult>(result);
        Assert.Equal("Index", redirect.ActionName);

        var payment = await db.Context.RentPayments.FindAsync(1);
        Assert.Equal(RentStatus.Paid, payment!.Status);
        Assert.Equal("UPI", payment.PaymentMethod);
        Assert.Equal(new DateTime(2026, 7, 3), payment.PaidDate);
        Assert.StartsWith("RCT-", payment.TxnId);
        Assert.Equal("paid at office", payment.Notes);
    }

    [Fact]
    public async Task Rent_MarkPending_reverses_a_payment()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "A-101", MonthlyRent = 12000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();
        db.Context.RentPayments.Add(new RentPayment
        {
            FlatId = 1,
            Month = new DateTime(2026, 7, 1),
            Amount = 12000m,
            Status = RentStatus.Paid,
            PaidDate = new DateTime(2026, 7, 3)
        });
        await db.Context.SaveChangesAsync();

        var controller = new RentController(db.Context);
        await controller.MarkPending(1);

        var payment = await db.Context.RentPayments.FindAsync(1);
        Assert.Equal(RentStatus.Pending, payment!.Status);
        Assert.Null(payment.PaidDate);
    }

    [Fact]
    public async Task Rent_MarkPaid_returns_NotFound_for_an_unknown_payment()
    {
        using var db = TestDatabase.CreateMigrated();
        var controller = new RentController(db.Context);

        Assert.IsType<NotFoundResult>(await controller.MarkPaid(7, "Cash", null, null, null));
    }

    [Fact]
    public async Task One_rent_row_per_flat_per_month_is_enforced_by_the_database()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "A-101", MonthlyRent = 9000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();

        var month = new DateTime(2026, 8, 1);
        db.Context.RentPayments.Add(new RentPayment { FlatId = 1, Month = month, Amount = 9000m });
        await db.Context.SaveChangesAsync();

        db.Context.RentPayments.Add(new RentPayment { FlatId = 1, Month = month, Amount = 9000m });
        await Assert.ThrowsAsync<DbUpdateException>(() => db.Context.SaveChangesAsync());
    }

    [Fact]
    public async Task Complaint_UpdateStatus_to_Closed_stamps_the_resolved_date()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Complaints.Add(new Complaint { FlatNumber = "D-404", Description = "No water" });
        await db.Context.SaveChangesAsync();

        var controller = new ComplaintsController(db.Context);
        await controller.UpdateStatus(1, ComplaintStatus.Closed);

        var complaint = await db.Context.Complaints.FindAsync(1);
        Assert.Equal(ComplaintStatus.Closed, complaint!.Status);
        Assert.NotNull(complaint.ResolvedAt);
    }

    [Fact]
    public async Task Parking_Release_frees_the_slot()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.ParkingSlots.Add(new ParkingSlot
        {
            SlotNumber = "P-12",
            VehicleNumber = "MH12XY9999",
            OwnerName = "Kiran",
            FlatNumber = "A-101",
            AllocatedDate = new DateTime(2026, 1, 1),
            IsOccupied = true
        });
        await db.Context.SaveChangesAsync();

        var controller = new ParkingController(db.Context);
        await controller.Release(1);

        var slot = await db.Context.ParkingSlots.FindAsync(1);
        Assert.False(slot!.IsOccupied);
        Assert.Null(slot.VehicleNumber);
        Assert.Null(slot.OwnerName);
        Assert.Null(slot.FlatNumber);
        Assert.Null(slot.AllocatedDate);
    }

    [Fact]
    public async Task Parking_Create_marks_a_slot_occupied_when_a_vehicle_is_given()
    {
        using var db = TestDatabase.CreateMigrated();
        var controller = new ParkingController(db.Context);

        await controller.Create(new ParkingSlot { SlotNumber = "P-01", VehicleNumber = "MH12AA0001" });
        await controller.Create(new ParkingSlot { SlotNumber = "P-02" });

        var slots = await db.Context.ParkingSlots.OrderBy(s => s.SlotNumber).ToListAsync();
        Assert.True(slots[0].IsOccupied);
        Assert.False(slots[1].IsOccupied);
    }

    [Fact]
    public async Task Water_ToggleTankerPaid_flips_status_and_books_the_expense()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.WaterTankers.Add(new WaterTanker
        {
            Date = new DateTime(2026, 5, 1),
            DriverName = "Anil",
            TankerSize = 6000,
            Amount = 900m,
            PaymentStatus = PaymentStatus.Pending
        });
        await db.Context.SaveChangesAsync();

        var controller = new WaterController(db.Context);
        await controller.ToggleTankerPaid(1);

        var tanker = await db.Context.WaterTankers.FindAsync(1);
        Assert.Equal(PaymentStatus.Paid, tanker!.PaymentStatus);

        var expense = Assert.Single(db.Context.Expenses);
        Assert.Equal(ExpenseCategory.Water, expense.Category);
        Assert.Equal(900m, expense.Amount);
        Assert.Equal(1, expense.WaterTankerId);
    }

    [Fact]
    public async Task Water_toggling_a_tanker_back_and_forth_books_the_cost_only_once()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.WaterTankers.Add(new WaterTanker
        {
            Date = new DateTime(2026, 5, 1),
            DriverName = "Anil",
            TankerSize = 6000,
            Amount = 900m,
            PaymentStatus = PaymentStatus.Pending
        });
        await db.Context.SaveChangesAsync();

        var controller = new WaterController(db.Context);

        await controller.ToggleTankerPaid(1);
        await controller.ToggleTankerPaid(1); // back to Pending — the cost is not ours yet
        Assert.Empty(db.Context.Expenses);

        await controller.ToggleTankerPaid(1);
        await controller.ToggleTankerPaid(1);
        await controller.ToggleTankerPaid(1); // Paid again

        var expense = Assert.Single(db.Context.Expenses);
        Assert.Equal(900m, expense.Amount);
    }

    [Fact]
    public async Task Water_editing_a_paid_tanker_keeps_its_expense_in_step()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.WaterTankers.Add(new WaterTanker
        {
            Date = new DateTime(2026, 5, 1),
            SupplierName = "Shri Tanker",
            DriverName = "Anil",
            TankerSize = 6000,
            Amount = 900m,
            PaymentStatus = PaymentStatus.Pending
        });
        await db.Context.SaveChangesAsync();

        var controller = new WaterController(db.Context);
        await controller.ToggleTankerPaid(1);

        await controller.EditTanker(1, new WaterTanker
        {
            Id = 1,
            Date = new DateTime(2026, 5, 3),
            SupplierName = "Shri Tanker",
            DriverName = "Anil",
            TankerSize = 6000,
            Amount = 1100m,
            PaymentStatus = PaymentStatus.Paid
        });

        var expense = Assert.Single(db.Context.Expenses);
        Assert.Equal(1100m, expense.Amount);
        Assert.Equal(new DateTime(2026, 5, 3), expense.Date);
    }

    [Fact]
    public async Task Water_a_tanker_added_as_already_paid_books_its_expense_immediately()
    {
        using var db = TestDatabase.CreateMigrated();
        var controller = new WaterController(db.Context);

        await controller.CreateTanker(new WaterTanker
        {
            Date = new DateTime(2026, 5, 6),
            SupplierName = "Jay Tanker",
            DriverName = "Sunil",
            TankerSize = 4000,
            Amount = 400m,
            PaymentStatus = PaymentStatus.Paid
        });

        var expense = Assert.Single(db.Context.Expenses);
        Assert.Equal(400m, expense.Amount);
        Assert.Equal(ExpenseCategory.Water, expense.Category);
    }

    [Fact]
    public async Task Water_a_tanker_added_as_pending_books_nothing_yet()
    {
        using var db = TestDatabase.CreateMigrated();
        var controller = new WaterController(db.Context);

        await controller.CreateTanker(new WaterTanker
        {
            Date = new DateTime(2026, 5, 6),
            SupplierName = "Jay Tanker",
            DriverName = "Sunil",
            TankerSize = 4000,
            Amount = 400m,
            PaymentStatus = PaymentStatus.Pending
        });

        Assert.Empty(db.Context.Expenses);
    }
}
