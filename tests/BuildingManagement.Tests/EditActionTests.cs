using BuildingManagement.Controllers;
using BuildingManagement.Models;
using Microsoft.AspNetCore.Mvc;
using Xunit;

namespace BuildingManagement.Tests;

/// <summary>
/// Covers the Edit actions added for Complaints, Notices, Expenses, Vendors,
/// Visitors and Water. The recurring risk in these is a full-entity update
/// silently wiping fields the form never posts (CreatedAt, PostedAt, CheckIn…).
/// </summary>
public class EditActionTests
{
    [Fact]
    public async Task Complaint_edit_updates_fields_and_keeps_the_reported_date()
    {
        using var db = TestDatabase.CreateMigrated();
        var reported = new DateTime(2026, 1, 5, 9, 30, 0);
        db.Context.Complaints.Add(new Complaint
        {
            FlatNumber = "A-101",
            Description = "Tap leaking",
            Category = "Plumbing",
            CreatedAt = reported
        });
        await db.Context.SaveChangesAsync();

        var controller = new ComplaintsController(db.Context);
        var result = await controller.Edit(1, new Complaint
        {
            Id = 1,
            FlatNumber = "A-102",
            Description = "Tap leaking badly",
            Category = "Plumbing",
            Priority = ComplaintPriority.High,
            AssignedTo = "Ramesh",
            Status = ComplaintStatus.InProgress
        });

        AssertRedirectsToIndex(result);
        var saved = await db.Context.Complaints.FindAsync(1);
        Assert.NotNull(saved);
        Assert.Equal("A-102", saved!.FlatNumber);
        Assert.Equal(ComplaintPriority.High, saved.Priority);
        Assert.Equal("Ramesh", saved.AssignedTo);
        Assert.Equal(reported, saved.CreatedAt);
        Assert.Null(saved.ResolvedAt);
    }

    [Fact]
    public async Task Complaint_edit_stamps_resolved_date_when_closed_and_clears_it_when_reopened()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Complaints.Add(new Complaint { FlatNumber = "B-201", Description = "Lift stuck" });
        await db.Context.SaveChangesAsync();

        var controller = new ComplaintsController(db.Context);

        await controller.Edit(1, new Complaint
        {
            Id = 1,
            FlatNumber = "B-201",
            Description = "Lift stuck",
            Status = ComplaintStatus.Closed
        });
        var closed = await db.Context.Complaints.FindAsync(1);
        Assert.NotNull(closed!.ResolvedAt);

        await controller.Edit(1, new Complaint
        {
            Id = 1,
            FlatNumber = "B-201",
            Description = "Lift stuck again",
            Status = ComplaintStatus.Open
        });
        var reopened = await db.Context.Complaints.FindAsync(1);
        Assert.Null(reopened!.ResolvedAt);
    }

    [Fact]
    public async Task Complaint_edit_returns_NotFound_for_a_mismatched_id()
    {
        using var db = TestDatabase.CreateMigrated();
        var controller = new ComplaintsController(db.Context);

        var result = await controller.Edit(1, new Complaint { Id = 2, FlatNumber = "X", Description = "Y" });

        Assert.IsType<NotFoundResult>(result);
    }

    [Fact]
    public async Task Complaint_edit_get_returns_NotFound_for_an_unknown_id()
    {
        using var db = TestDatabase.CreateMigrated();
        var controller = new ComplaintsController(db.Context);

        Assert.IsType<NotFoundResult>(await controller.Edit(99));
    }

    [Fact]
    public async Task Notice_edit_keeps_the_original_posted_date()
    {
        using var db = TestDatabase.CreateMigrated();
        var posted = new DateTime(2026, 2, 14, 8, 0, 0);
        db.Context.Notices.Add(new Notice { Title = "Water cut", Content = "10am-2pm", PostedAt = posted });
        await db.Context.SaveChangesAsync();

        var controller = new NoticesController(db.Context);
        var result = await controller.Edit(1, new Notice
        {
            Id = 1,
            Title = "Water cut — revised",
            Content = "11am-3pm",
            IsPinned = true
        });

        AssertRedirectsToIndex(result);
        var saved = await db.Context.Notices.FindAsync(1);
        Assert.Equal("Water cut — revised", saved!.Title);
        Assert.Equal("11am-3pm", saved.Content);
        Assert.True(saved.IsPinned);
        Assert.Equal(posted, saved.PostedAt);
    }

    [Fact]
    public async Task Expense_edit_updates_every_field()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Expenses.Add(new Expense
        {
            Date = new DateTime(2026, 3, 1),
            Category = ExpenseCategory.Other,
            Description = "Misc",
            Amount = 500m
        });
        await db.Context.SaveChangesAsync();

        var controller = new ExpensesController(db.Context);
        var result = await controller.Edit(1, new Expense
        {
            Id = 1,
            Date = new DateTime(2026, 3, 4),
            Category = ExpenseCategory.Cleaning,
            Description = "Housekeeping supplies",
            Amount = 1250.50m,
            HasBill = true,
            Notes = "Bill #442"
        });

        AssertRedirectsToIndex(result);
        var saved = await db.Context.Expenses.FindAsync(1);
        Assert.Equal(new DateTime(2026, 3, 4), saved!.Date);
        Assert.Equal(ExpenseCategory.Cleaning, saved.Category);
        Assert.Equal(1250.50m, saved.Amount);
        Assert.True(saved.HasBill);
        Assert.Equal("Bill #442", saved.Notes);
    }

    [Fact]
    public async Task Vendor_edit_updates_contract_details_and_active_flag()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Vendors.Add(new Vendor { Name = "Shree Water", Category = "Water", ContractAmount = 10000m });
        await db.Context.SaveChangesAsync();

        var controller = new VendorsController(db.Context);
        var result = await controller.Edit(1, new Vendor
        {
            Id = 1,
            Name = "Shree Water Suppliers",
            Category = "Water",
            Phone = "9876543210",
            ContractStart = new DateTime(2026, 1, 1),
            ContractEnd = new DateTime(2026, 12, 31),
            ContractAmount = 18000m,
            IsActive = false
        });

        AssertRedirectsToIndex(result);
        var saved = await db.Context.Vendors.FindAsync(1);
        Assert.Equal("Shree Water Suppliers", saved!.Name);
        Assert.Equal(18000m, saved.ContractAmount);
        Assert.Equal(new DateTime(2026, 12, 31), saved.ContractEnd);
        Assert.False(saved.IsActive);
    }

    [Fact]
    public async Task Visitor_edit_does_not_disturb_the_gate_check_in_state()
    {
        using var db = TestDatabase.CreateMigrated();
        var checkIn = new DateTime(2026, 4, 2, 18, 15, 0);
        db.Context.Visitors.Add(new Visitor
        {
            Name = "Suresh",
            FlatNumber = "C-303",
            CheckIn = checkIn,
            IsInside = true
        });
        await db.Context.SaveChangesAsync();

        var controller = new VisitorsController(db.Context);
        var result = await controller.Edit(1, new Visitor
        {
            Id = 1,
            Name = "Suresh Patil",
            Phone = "9800000000",
            VehicleNumber = "MH12AB1234",
            FlatNumber = "C-304",
            Purpose = "Delivery",
            StaffName = "Guard 1",
            // A crafted post trying to fake the gate state:
            CheckIn = new DateTime(2020, 1, 1),
            CheckOut = new DateTime(2020, 1, 1),
            IsInside = false
        });

        AssertRedirectsToIndex(result);
        var saved = await db.Context.Visitors.FindAsync(1);
        Assert.Equal("Suresh Patil", saved!.Name);
        Assert.Equal("C-304", saved.FlatNumber);
        Assert.Equal(checkIn, saved.CheckIn);
        Assert.Null(saved.CheckOut);
        Assert.True(saved.IsInside);
    }

    [Fact]
    public async Task Water_tanker_edit_updates_the_entry()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.WaterTankers.Add(new WaterTanker
        {
            Date = new DateTime(2026, 5, 1),
            SupplierName = "Jal",
            TankerSize = 6000,
            Amount = 900m
        });
        await db.Context.SaveChangesAsync();

        var controller = new WaterController(db.Context);
        var result = await controller.EditTanker(1, new WaterTanker
        {
            Id = 1,
            Date = new DateTime(2026, 5, 2),
            SupplierName = "Jal Suppliers",
            DriverName = "Anil",
            TankerSize = 10000,
            Amount = 1400m,
            PaymentStatus = PaymentStatus.Paid
        });

        AssertRedirectsToIndex(result);
        var saved = await db.Context.WaterTankers.FindAsync(1);
        Assert.Equal(10000, saved!.TankerSize);
        Assert.Equal(1400m, saved.Amount);
        Assert.Equal("Anil", saved.DriverName);
        Assert.Equal(PaymentStatus.Paid, saved.PaymentStatus);
    }

    [Fact]
    public async Task Water_tanker_edit_books_exactly_one_expense_when_it_turns_paid()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.WaterTankers.Add(new WaterTanker { Date = new DateTime(2026, 5, 1), Amount = 900m });
        await db.Context.SaveChangesAsync();

        var controller = new WaterController(db.Context);
        await controller.EditTanker(1, new WaterTanker
        {
            Id = 1,
            Date = new DateTime(2026, 5, 1),
            TankerSize = 6000,
            Amount = 950m,
            PaymentStatus = PaymentStatus.Paid
        });

        var expense = Assert.Single(db.Context.Expenses);
        Assert.Equal(950m, expense.Amount);
        Assert.Equal(1, expense.WaterTankerId);
    }

    [Fact]
    public async Task Water_tanker_edit_back_to_pending_takes_the_expense_away_again()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.WaterTankers.Add(new WaterTanker
        {
            Date = new DateTime(2026, 5, 1),
            Amount = 900m,
            PaymentStatus = PaymentStatus.Paid
        });
        await db.Context.SaveChangesAsync();

        var controller = new WaterController(db.Context);
        await controller.EditTanker(1, new WaterTanker
        {
            Id = 1,
            Date = new DateTime(2026, 5, 1),
            TankerSize = 6000,
            Amount = 900m,
            PaymentStatus = PaymentStatus.Paid
        });
        Assert.Single(db.Context.Expenses);

        await controller.EditTanker(1, new WaterTanker
        {
            Id = 1,
            Date = new DateTime(2026, 5, 1),
            TankerSize = 6000,
            Amount = 900m,
            PaymentStatus = PaymentStatus.Pending
        });

        Assert.Empty(db.Context.Expenses);
    }

    [Fact]
    public async Task Water_bill_edit_updates_the_entry()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.MunicipalWaterBills.Add(new MunicipalWaterBill
        {
            Month = new DateTime(2026, 6, 1),
            Units = 400,
            Amount = 3200m
        });
        await db.Context.SaveChangesAsync();

        var controller = new WaterController(db.Context);
        var result = await controller.EditBill(1, new MunicipalWaterBill
        {
            Id = 1,
            Month = new DateTime(2026, 6, 1),
            Units = 455,
            Amount = 3640m,
            DueDate = new DateTime(2026, 7, 10),
            Status = PaymentStatus.Paid
        });

        AssertRedirectsToIndex(result);
        var saved = await db.Context.MunicipalWaterBills.FindAsync(1);
        Assert.Equal(455, saved!.Units);
        Assert.Equal(3640m, saved.Amount);
        Assert.Equal(new DateTime(2026, 7, 10), saved.DueDate);
        Assert.Equal(PaymentStatus.Paid, saved.Status);
    }

    [Fact]
    public async Task Water_bill_edit_returns_NotFound_for_an_unknown_id()
    {
        using var db = TestDatabase.CreateMigrated();
        var controller = new WaterController(db.Context);

        Assert.IsType<NotFoundResult>(await controller.EditBill(42));
    }

    private static void AssertRedirectsToIndex(IActionResult result)
    {
        var redirect = Assert.IsType<RedirectToActionResult>(result);
        Assert.Equal("Index", redirect.ActionName);
    }
}
