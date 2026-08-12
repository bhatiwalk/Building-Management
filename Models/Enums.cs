namespace BuildingManagement.Models;

public enum FlatStatus
{
    Active,
    Vacant,
    Pending
}

public enum PaymentStatus
{
    Paid,
    Pending
}

public enum RentStatus
{
    Paid,
    Pending,
    Overdue
}

public enum EmploymentType
{
    FullTime,
    PartTime,
    Contract
}

public enum ComplaintStatus
{
    Open,
    InProgress,
    Closed
}

public enum ComplaintPriority
{
    Low,
    Medium,
    High
}

public enum ExpenseCategory
{
    Water,
    Electricity,
    Maintenance,
    Cleaning,
    Security,
    Gardening,
    Other
}