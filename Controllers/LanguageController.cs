using Microsoft.AspNetCore.Mvc;

namespace BuildingManagement.Controllers;

public class LanguageController : Controller
{
    public IActionResult Set(string lang, string? returnUrl)
    {
        Response.Cookies.Append("lang", lang == "mr" ? "mr" : "en", new CookieOptions
        {
            Expires = DateTimeOffset.UtcNow.AddYears(1),
            IsEssential = true,
            SameSite = SameSiteMode.Lax
        });

        return Redirect(string.IsNullOrWhiteSpace(returnUrl) ? "/" : returnUrl);
    }
}