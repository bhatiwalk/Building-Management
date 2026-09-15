using BuildingManagement.Controllers;
using BuildingManagement.Models;
using BuildingManagement.Models.ViewModels;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace BuildingManagement.Tests;

/// <summary>
/// The Delete actions added for Rent, Salaries and Water, plus the Monthly Report
/// switching from billed rent to rent that actually came in.
/// </summary>
public class DeleteAndReportTests
{
    private static readonly DateTime May = new(2026, 5, 1);

    // ---------- First visit to a month ----------

    [Fact]
    public async Task Rent_rows_created_on_first_visit_reach_the_page_with_real_ids()
    {
        // Regression: the page used to get untracked copies (Id 0), so the very first
        // Collect / Receipt click of a month went to /Rent/MarkPaid/0 and 404'd.
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "101", MonthlyRent = 12000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();

        var controller = new RentController(db.Context);
        var view = Assert.IsType<ViewResult>(await controller.Index(May.Month, May.Year));
        var model = Assert.IsType<RentIndexViewModel>(view.Model);

        var row = Assert.Single(model.Payments);
        Assert.NotEqual(0, row.Id);
        Assert.Equal("101", row.Flat!.FlatNumber);
        Assert.NotNull(await db.Context.RentPayments.FindAsync(row.Id));
    }

    [Fact]
    public async Task Salary_sheets_created_on_first_visit_reach_the_page_with_real_ids()
    {
        // Regression: "Pay Salary" on a freshly generated month posted to id 0 and
        // silently did nothing.
        using var db = TestDatabase.CreateMigrated();
        db.Context.Staff.Add(new Staff { Name = "Ramesh", Role = "Watchman", MonthlySalary = 8500m });
        await db.Context.SaveChangesAsync();

        var controller = new SalariesController(db.Context);
        var view = Assert.IsType<ViewResult>(await controller.Index(May.Month, May.Year));
        var sheet = Assert.Single(Assert.IsType<List<SalarySheet>>(view.Model));

        Assert.NotEqual(0, sheet.Id);
        Assert.Equal("Ramesh", sheet.Staff!.Name);

        await controller.MarkPaid(sheet.Id);
        Assert.Equal(PaymentStatus.Paid, (await db.Context.SalarySheets.FindAsync(sheet.Id))!.Status);
    }

    // ---------- Rent ----------

    [Fact]
    public async Task Rent_delete_removes_the_entry()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "101", MonthlyRent = 12000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();
        db.Context.RentPayments.Add(new RentPayment { FlatId = 1, Month = May, Amount = 12000m, Status = RentStatus.Paid });
        await db.Context.SaveChangesAsync();

        var controller = new RentController(db.Context);
        var result = await controller.Delete(1);

        var redirect = Assert.IsType<RedirectToActionResult>(result);
        Assert.Equal("Index", redirect.ActionName);
        Assert.Equal(5, redirect.RouteValues!["month"]);
        Assert.Equal(2026, redirect.RouteValues["year"]);
        Assert.Empty(db.Context.RentPayments);
    }

    [Fact]
    public async Task Rent_delete_on_an_occupied_flat_leaves_a_clean_pending_row_next_time()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "101", MonthlyRent = 12000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();
        db.Context.RentPayments.Add(new RentPayment
        {
            FlatId = 1,
            Month = May,
            Amount = 12000m,
            Status = RentStatus.Paid,
            TxnId = "WRONG-ENTRY",
            PaymentMethod = "Cash"
        });
        await db.Context.SaveChangesAsync();

        var controller = new RentController(db.Context);
        await controller.Delete(1);
        await controller.Index(May.Month, May.Year);

        var row = Assert.Single(db.Context.RentPayments);
        Assert.Equal(RentStatus.Pending, row.Status);
        Assert.Null(row.TxnId);
    }

    [Fact]
    public async Task Rent_delete_for_a_vacant_flat_stays_deleted()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "401", MonthlyRent = 12000m, Status = FlatStatus.Vacant });
        await db.Context.SaveChangesAsync();
        db.Context.RentPayments.Add(new RentPayment { FlatId = 1, Month = May, Amount = 12000m });
        await db.Context.SaveChangesAsync();

        var controller = new RentController(db.Context);
        await controller.Delete(1);
        await controller.Index(May.Month, May.Year);

        Assert.Empty(db.Context.RentPayments);
    }

    [Fact]
    public async Task Rent_receipt_shows_the_payment_with_its_flat()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "101", TenantName = "Rahul", MonthlyRent = 12000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();
        db.Context.RentPayments.Add(new RentPayment
        {
            FlatId = 1,
            Month = May,
            Amount = 12000m,
            Status = RentStatus.Paid,
            TxnId = "RCT-001"
        });
        await db.Context.SaveChangesAsync();

        var controller = new RentController(db.Context);
        var view = Assert.IsType<ViewResult>(await controller.Receipt(1));
        var payment = Assert.IsType<RentPayment>(view.Model);

        Assert.Equal("RCT-001", payment.TxnId);
        Assert.Equal("101", payment.Flat!.FlatNumber);
        Assert.Equal("Rahul", payment.Flat.TenantName);
    }

    [Fact]
    public async Task Rent_receipt_for_an_unknown_id_is_not_found()
    {
        using var db = TestDatabase.CreateMigrated();
        var controller = new RentController(db.Context);

        Assert.IsType<NotFoundResult>(await controller.Receipt(99));
    }

    // ---------- Salaries ----------

    [Fact]
    public async Task Salary_delete_removes_the_sheet()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Staff.Add(new Staff { Name = "Ramesh", Role = "Watchman", MonthlySalary = 8500m });
        await db.Context.SaveChangesAsync();
        db.Context.SalarySheets.Add(new SalarySheet { StaffId = 1, Month = May, BasicSalary = 8500m, NetPay = 8500m });
        await db.Context.SaveChangesAsync();

        var controller = new SalariesController(db.Context);
        await controller.Delete(1);

        Assert.Empty(db.Context.SalarySheets);
    }

    [Fact]
    public async Task Salary_delete_wipes_a_wrong_deduction_and_the_month_regenerates_cleanly()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Staff.Add(new Staff { Name = "Ramesh", Role = "Watchman", MonthlySalary = 8500m });
        await db.Context.SaveChangesAsync();
        db.Context.SalarySheets.Add(new SalarySheet
        {
            StaffId = 1,
            Month = May,
            BasicSalary = 8500m,
            Deductions = 5000m,
            NetPay = 3500m,
            Status = PaymentStatus.Paid
        });
        await db.Context.SaveChangesAsync();

        var controller = new SalariesController(db.Context);
        await controller.Delete(1);
        await controller.Index(May.Month, May.Year);

        var sheet = Assert.Single(db.Context.SalarySheets);
        Assert.Equal(0m, sheet.Deductions);
        Assert.Equal(8500m, sheet.NetPay);
        Assert.Equal(PaymentStatus.Pending, sheet.Status);
    }

    [Fact]
    public async Task Salary_slip_shows_the_sheet_with_its_staff_member()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Staff.Add(new Staff { Name = "Ramesh", Role = "Watchman", MonthlySalary = 8500m });
        await db.Context.SaveChangesAsync();
        db.Context.SalarySheets.Add(new SalarySheet
        {
            StaffId = 1,
            Month = May,
            BasicSalary = 8500m,
            Deductions = 500m,
            NetPay = 8000m
        });
        await db.Context.SaveChangesAsync();

        var controller = new SalariesController(db.Context);
        var view = Assert.IsType<ViewResult>(await controller.Slip(1));
        var sheet = Assert.IsType<SalarySheet>(view.Model);

        Assert.Equal(8000m, sheet.NetPay);
        Assert.Equal("Ramesh", sheet.Staff!.Name);
    }

    // ---------- Water ----------

    [Fact]
    public async Task Water_deleting_a_tanker_takes_its_expense_with_it()
    {
        using var db = TestDatabase.CreateMigrated();
        var controller = new WaterController(db.Context);

        await controller.CreateTanker(new WaterTanker
        {
            Date = May,
            DriverName = "Anil",
            TankerSize = 6000,
            Amount = 900m,
            PaymentStatus = PaymentStatus.Paid
        });
        Assert.Single(db.Context.Expenses);

        await controller.DeleteTanker(1);

        Assert.Empty(db.Context.WaterTankers);
        Assert.Empty(db.Context.Expenses);
    }

    [Fact]
    public async Task Water_deleting_a_tanker_leaves_unrelated_expenses_alone()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Expenses.Add(new Expense
        {
            Date = May,
            Category = ExpenseCategory.Electricity,
            Description = "Common area lights",
            Amount = 1850m
        });
        await db.Context.SaveChangesAsync();

        var controller = new WaterController(db.Context);
        await controller.CreateTanker(new WaterTanker { Date = May, Amount = 900m, PaymentStatus = PaymentStatus.Paid });
        await controller.DeleteTanker(1);

        var expense = Assert.Single(db.Context.Expenses);
        Assert.Equal(ExpenseCategory.Electricity, expense.Category);
    }

    [Fact]
    public async Task Water_deleting_a_municipal_bill_removes_it()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.MunicipalWaterBills.Add(new MunicipalWaterBill { Month = May, Units = 340, Amount = 2400m });
        await db.Context.SaveChangesAsync();

        var controller = new WaterController(db.Context);
        await controller.DeleteBill(1);

        Assert.Empty(db.Context.MunicipalWaterBills);
    }

    // ---------- Monthly Report ----------

    [Fact]
    public async Task Report_income_counts_only_rent_that_was_actually_collected()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.AddRange(
            new Flat { FlatNumber = "101", MonthlyRent = 12000m, Status = FlatStatus.Active },
            new Flat { FlatNumber = "102", MonthlyRent = 10000m, Status = FlatStatus.Active },
            new Flat { FlatNumber = "201", MonthlyRent = 8000m, Status = FlatStatus.Pending });
        await db.Context.SaveChangesAsync();

        db.Context.RentPayments.AddRange(
            new RentPayment { FlatId = 1, Month = May, Amount = 12000m, Status = RentStatus.Paid },
            new RentPayment { FlatId = 2, Month = May, Amount = 10000m, Status = RentStatus.Pending },
            new RentPayment { FlatId = 3, Month = May, Amount = 8000m, Status = RentStatus.Overdue });
        await db.Context.SaveChangesAsync();

        var controller = new ReportsController(db.Context);
        var view = Assert.IsType<ViewResult>(await controller.Index(May.Month, May.Year));
        var report = Assert.IsType<ReportViewModel>(view.Model);

        Assert.Equal(30000m, report.RentBilled);
        Assert.Equal(12000m, report.RentIncome);   // only the one Paid row
        Assert.Equal(12000m, report.TotalIncome);
        Assert.Equal(18000m, report.OverdueRent);  // Pending + Overdue
    }

    [Fact]
    public async Task Report_net_profit_follows_the_money_that_arrived()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "101", MonthlyRent = 12000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();
        db.Context.RentPayments.Add(new RentPayment { FlatId = 1, Month = May, Amount = 12000m, Status = RentStatus.Pending });
        db.Context.Expenses.Add(new Expense { Date = May.AddDays(3), Category = ExpenseCategory.Cleaning, Description = "Cleaning", Amount = 2000m });
        await db.Context.SaveChangesAsync();

        var controller = new ReportsController(db.Context);
        var view = Assert.IsType<ViewResult>(await controller.Index(May.Month, May.Year));
        var report = Assert.IsType<ReportViewModel>(view.Model);

        // Nothing collected, ₹2000 spent — the month is ₹2000 down, not ₹10000 up.
        Assert.Equal(0m, report.RentIncome);
        Assert.Equal(-2000m, report.NetProfit);
    }

    [Fact]
    public async Task Report_counts_a_month_with_no_rent_rows_as_zero_income()
    {
        using var db = TestDatabase.CreateMigrated();
        db.Context.Flats.Add(new Flat { FlatNumber = "101", MonthlyRent = 12000m, Status = FlatStatus.Active });
        await db.Context.SaveChangesAsync();

        var controller = new ReportsController(db.Context);
        var view = Assert.IsType<ViewResult>(await controller.Index(May.Month, May.Year));
        var report = Assert.IsType<ReportViewModel>(view.Model);

        Assert.Equal(0m, report.RentBilled);
        Assert.Equal(0m, report.RentIncome);
        Assert.Equal(0m, report.OverdueRent);
    }
}
