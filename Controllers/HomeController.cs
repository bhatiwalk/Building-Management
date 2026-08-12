using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace BuildingManagement.Controllers;

public class HomeController : Controller
{
    [Authorize]
    public IActionResult Index()
    {
        if (User.IsInRole("Tenant"))
            return RedirectToAction("Index", "TenantPortal");
        if (User.IsInRole("Staff"))
            return RedirectToAction("Index", "StaffPortal");
        return RedirectToAction("Index", "Dashboard");
    }
}