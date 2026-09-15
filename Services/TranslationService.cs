using System.Globalization;

namespace BuildingManagement.Services;

public static class L
{
    private static bool IsMr =>
        CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "mr";

    private static readonly Dictionary<string, string> Mr = new();

    private static void Add(string en, string mr) => Mr.TryAdd(en, mr);

    static L()
    {
        // ---------- Common / Layout ----------
        Add("Sadguru Building Management", "सद्गुरू इमारत व्यवस्थापन");
        Add("Developed by Microkernel IT Services", "मायक्रोकर्नल आयटी सर्व्हिसेस द्वारे विकसित");
        Add("My Space", "माझी जागा");
        Add("My Dashboard", "माझा डॅशबोर्ड");
        Add("Main", "मुख्य");
        Add("My Work", "माझी कामे");
        Add("Modules", "विभाग");
        Add("Complaints", "तक्रारी");
        Add("Visitors", "अभ्यागत");
        Add("Notice Board", "नोटीस बोर्ड");
        Add("Dashboard", "डॅशबोर्ड");
        Add("Flats", "फ्लॅट");
        Add("Rent Collection", "भाडे वसुली");
        Add("Staff", "कर्मचारी");
        Add("Water", "पाणी");
        Add("Expenses", "खर्च");
        Add("Parking", "पार्किंग");
        Add("Vendors", "पुरवठादार");
        Add("Monthly Report", "मासिक अहवाल");
        Add("Reports", "अहवाल");
        Add("Demo Version 1.0", "डेमो आवृत्ती 1.0");
        Add("Logout", "बाहेर पडा");
        Add("Language", "भाषा");
        Add("Home Page", "मुख्य पान");
        Add("Welcome", "स्वागत");
        Add("Privacy Policy", "गोपनीयता धोरण");

        // ---------- Login ----------
        Add("Login", "लॉगिन");
        Add("Email / Username", "ईमेल / युझरनेम");
        Add("Password", "पासवर्ड");
        Add("Demo Logins:", "डेमो लॉगिन्स:");
        Add("Admin:", "प्रशासक:");
        Add("Staff:", "कर्मचारी:");
        Add("Tenant:", "रहिवासी:");

        // ---------- Access Denied ----------
        Add("Access Denied", "प्रवेश नाकारला");
        Add("You do not have permission to access this page.", "या पानावर जाण्याची तुमची परवानगी नाही.");
        Add("Back to Dashboard", "डॅशबोर्डकडे परत जा");

        // ---------- Dashboard ----------
        Add("Welcome! Today's info at a glance", "स्वागत! आजची माहिती एका नजरेत");
        Add("Total Flats", "एकूण फ्लॅट");
        Add("occupied", "वापरात");
        Add("vacant", "रिकामे");
        Add("Rent Collected", "भाडे जमा");
        Add("flats paid", "फ्लॅट्सने भाडे दिले");
        Add("Overdue Rent", "थकीत भाडे");
        Add("flats overdue", "फ्लॅट थकीत");
        Add("full-time & part-time", "पूर्णवेळ व अर्धवेळ");
        Add("Water Expense", "पाणी खर्च");
        Add("tankers this month", "या महिन्यातील टँकर");
        Add("open", "खुल्या");
        Add("in progress", "प्रगतीपथावर");
        Add("Total Deposit", "एकूण ठेव");
        Add("tenants", "रहिवासी");
        Add("Net Income", "निव्वळ उत्पन्न");
        Add("after all expenses", "सर्व खर्चानंतर");
        Add("Rent Status", "भाडे स्थिती");
        Add("This month's rent", "या महिन्याचे भाडे");
        Add("Flat", "फ्लॅट");
        Add("Tenant", "किरायेदार");
        Add("Rent", "भाडे");
        Add("Status", "स्थिती");
        Add("Paid", "जमा");
        Add("Pending", "प्रलंबित");
        Add("Recent Complaints", "अलीकडील तक्रारी");
        Add("of", "मधून");
        Add("Open", "खुली");
        Add("Progress", "प्रगती");
        Add("Closed", "बंद");
        Add("Error", "त्रुटी");
        Add("An error occurred while processing your request.", "तुमची विनंती प्रक्रिया करताना त्रुटी आली.");

        // ---------- Rent ----------
        Add("Collect monthly rent and view dues", "मासिक भाडे जमा करा आणि थकीत बघा");
        Add("View", "पहा");
        Add("Collected", "जमा केले");
        Add("Overdue", "थकीत");
        Add("Rent List", "भाडे यादी");
        Add("Payment Method", "पैसे देण्याची पद्धत");
        Add("Paid Date", "जमा दिनांक");
        Add("Receipt", "पावती");
        Add("Action", "क्रिया");
        Add("Collect", "पैसे घ्या");
        Add("Mark Pending", "प्रलंबित करा");
        Add("Collect Payment", "पैसे जमा करा");
        Add("Month:", "महिना:");
        Add("Amount:", "रक्कम:");
        Add("Receipt / Txn No.", "पावती / ट्रान्झेक्शन क्र.");
        Add("or auto-generated", "किंवा आपोआप तयार होईल");
        Add("Notes", "टिपा");
        Add("Cancel", "रद्द करा");
        Add("Submit", "जमा करा");
        Add("Total", "एकूण");

        // ---------- Flats ----------
        Add("Flats Management", "फ्लॅट व्यवस्थापन");
        Add("Tenant, rent, deposit all info", "किरायेदार, भाडे, ठेव सर्व माहिती");
        Add("Add Flat", "फ्लॅट जोडा");
        Add("Occupied", "वापरात");
        Add("Vacant", "रिकामे");
        Add("All Flats List", "सर्व फ्लॅट यादी");
        Add("Monthly Income", "मासिक उत्पन्न");
        Add("Flat No.", "फ्लॅट क्र.");
        Add("Phone", "फोन");
        Add("Rent/month", "भाडे/महिना");
        Add("Deposit", "ठेव");
        Add("Check-in", "प्रवेश तारीख");
        Add("Lease End", "करार शेवट");
        Add("Active", "सक्रिय");
        Add("— Vacant —", "— रिकामे —");
        Add("Delete this Flat?", "फ्लॅट हटवायचा?");
        Add("Add New Flat / Tenant", "नवीन फ्लॅट / रहिवासी जोडा");
        Add("Back", "मागे");
        Add("Flat Type", "फ्लॅट प्रकार");
        Add("Tenant Name", "किरायेदाराचे नाव");
        Add("Phone Number", "फोन नंबर");
        Add("Aadhar / ID Number", "आधार / ओळखपत्र क्र.");
        Add("Emergency Contact", "आपत्कालीन संपर्क");
        Add("Monthly Rent (₹)", "मासिक भाडे (₹)");
        Add("Security Deposit (₹)", "सुरक्षा ठेव (₹)");
        Add("Check-in Date", "प्रवेश तारीख");
        Add("Lease End Date", "करार संपण्याची तारीख");
        Add("Members / Family Details", "सदस्य / कुटुंब तपशील");
        Add("Save", "जतन करा");
        Add("Edit Flat", "फ्लॅट संपादित करा");

        // ---------- Staff ----------
        Add("Staff Management", "कर्मचारी व्यवस्थापन");
        Add("Staff, salaries, attendance", "कर्मचारी, पगार, हजेरी");
        Add("Add Staff", "कर्मचारी जोडा");
        Add("Total Staff", "एकूण कर्मचारी");
        Add("Monthly Payroll", "मासिक वेतन");
        Add("Salary Sheet", "पगार पत्रक");
        Add("View →", "पहा →");
        Add("Staff List", "कर्मचारी यादी");
        Add("Name", "नाव");
        Add("Role", "कार्यभार");
        Add("Salary/month", "पगार/महिना");
        Add("Join Date", "रुजू दिनांक");
        Add("Type", "प्रकार");
        Add("Full-time", "पूर्णवेळ");
        Add("Part-time", "अर्धवेळ");
        Add("Contract", "करार");
        Add("Pay Salary", "पगार द्या");
        Add("Delete this Staff?", "कर्मचारी हटवायचा?");
        Add("Add New Staff", "नवीन कर्मचारी जोडा");
        Add("Role / Work", "कार्यभार / काम");
        Add("Aadhar Number", "आधार क्र.");
        Add("Monthly Salary (₹)", "मासिक पगार (₹)");
        Add("Employment Type", "नोकरीचा प्रकार");
        Add("Address", "पत्ता");
        Add("Edit Staff", "कर्मचारी संपादित करा");

        // ---------- Salaries ----------
        Add("Total:", "एकूण:");
        Add("Paid:", "दिले:");
        Add("Pending:", "बाकी:");
        Add("Basic Salary", "मूळ पगार");
        Add("Deductions", "वजावट");
        Add("Net Pay", "निव्वळ देय");
        Add("Date Paid", "पैसे दिल्याची तारीख");
        Add("✓ Paid", "✓ दिले");

        // ---------- Water ----------
        Add("Water Management", "पाणी व्यवस्थापन");
        Add("Municipal bill + Daily tanker tracking", "नगरपालिका बिल + दैनिक टँकर नोंद");
        Add("Bill Entry", "बिल नोंद");
        Add("Tanker Entry", "टँकर नोंद");
        Add("Municipal Bill", "नगरपालिका बिल");
        Add("pending bills", "प्रलंबित बिल");
        Add("Tanker Expense", "टँकर खर्च");
        Add("tanks", "टँक");
        Add("total", "एकूण");
        Add("Total Water Expense", "एकूण पाणी खर्च");
        Add("per flat/month", "प्रति फ्लॅट/महिना");
        Add("Municipal Water Bill", "नगरपालिका पाणी बिल");
        Add("Month", "महिना");
        Add("Units", "युनिट्स");
        Add("Amount", "रक्कम");
        Add("Toggle", "बदला");
        Add("Tanker Entries", "टँकर नोंदी");
        Add("Date", "दिनांक");
        Add("Size", "आकार");
        Add("Supplier · Driver", "पुरवठादार · चालक");
        Add("Litres", "लिटर");
        Add("Driver:", "चालक:");
        Add("Due Date", "नियत दिनांक");
        Add("Bill Amount (₹)", "बिल रक्कम (₹)");
        Add("Water Tanker Entry", "पाणी टँकर नोंद");
        Add("Tanker Size", "टँकर आकार");
        Add("Supplier Name", "पुरवठादार नाव");
        Add("Driver Name", "चालकाचे नाव");
        Add("Amount (₹)", "रक्कम (₹)");
        Add("Payment Status", "पैसे भरण्याची स्थिती");

        // ---------- Complaints ----------
        Add("Record & manage residents' complaints", "रहिवाशांच्या तक्रारी नोंद व व्यवस्थापन");
        Add("Register Complaint", "तक्रार नोंदवा");
        Add("In Progress", "प्रगतीपथावर");
        Add("Complaint List", "तक्रार यादी");
        Add("Assigned:", "नियुक्त:");
        Add("Staff Assign", "कर्मचाऱ्याला द्या");
        Add("Resolved", "निकाली");
        Add("Reopen", "पुन्हा उघडा");
        Add("Send Notice", "नोटीस पाठवा");
        Add("Notice sent!", "नोटीस पाठवली!");
        Add("Delete this complaint?", "तक्रार हटवायची?");
        Add("Flat Number", "फ्लॅट क्र.");
        Add("Category", "श्रेणी");
        Add("Priority", "प्राथमिकता");
        Add("Complaint Description", "तक्रार विवरण");
        Add("Register", "नोंदवा");
        Add("High", "उच्च");
        Add("Medium", "मध्यम");
        Add("Low", "कमी");
        Add("Closed ✓", "बंद ✓");

        // ---------- Expenses ----------
        Add("Expense Entry", "खर्च नोंद");
        Add("All building expenses", "इमारतीचे सर्व खर्च");
        Add("Add Expense", "खर्च जोडा");
        Add("Total Expense", "एकूण खर्च");
        Add("Expense List", "खर्च यादी");
        Add("Description", "विवरण");
        Add("Bill", "बिल");
        Add("No expenses this month.", "या महिन्यात खर्च नाही.");
        Add("Delete this expense?", "खर्च हटवायचा?");
        Add("Sub-total", "उप-एकूण");
        Add("Has Bill?", "बिल आहे का?");
        Add("✓ Yes", "✓ होय");
        Add("✗ No", "✗ नाही");

        // ---------- Parking ----------
        Add("Parking Management", "पार्किंग व्यवस्थापन");
        Add("Slot allocation & vehicle log", "स्लॉट वाटप व वाहन नोंद");
        Add("Add Slot", "स्लॉट जोडा");
        Add("Total Slots", "एकूण स्लॉट");
        Add("Available", "उपलब्ध");
        Add("All Slots", "सर्व स्लॉट");
        Add("Slot", "स्लॉट");
        Add("Location", "स्थान");
        Add("Vehicle No.", "वाहन क्र.");
        Add("Owner", "मालक");
        Add("Charge", "शुल्क");
        Add("Release this slot?", "स्लॉट रिकामा करायचा?");
        Add("Release", "रिकामा करा");
        Add("Delete this slot?", "स्लॉट हटवायचा?");
        Add("New Parking Slot", "नवीन पार्किंग स्लॉट");
        Add("Monthly Charge (₹)", "मासिक शुल्क (₹)");
        Add("Edit Parking Slot", "पार्किंग स्लॉट संपादित करा");
        Add("Parking Slot Edit", "पार्किंग स्लॉट संपादन");

        // ---------- Visitors ----------
        Add("Visitor Log", "अभ्यागत नोंद");
        Add("Security gate entry/exit", "सुरक्षा गेट प्रवेश/निर्गमन");
        Add("Visitor Entry", "अभ्यागत नोंद");
        Add("Total Visitors", "एकूण अभ्यागत");
        Add("Inside", "आत असलेले");
        Add("Visitor List", "अभ्यागत यादी");
        Add("Check-out", "निर्गमन वेळ");
        Add("Returned home", "घरी परतले");
        Add("Delete this entry?", "नोंद हटवायची?");
        Add("Register Visitor Entry", "अभ्यागत नोंदवा");
        Add("Visitor Name", "अभ्यागताचे नाव");
        Add("Purpose", "कारण");
        Add("Security / Staff", "सुरक्षा / कर्मचारी");
        Add("Make Entry", "नोंद करा");

        // ---------- Vendors ----------
        Add("Vendors & Suppliers", "पुरवठादार व ठेकेदार");
        Add("Contractors, contracts, payment tracking", "ठेकेदार, करार, पैसे ट्रॅकिंग");
        Add("Add Vendor", "पुरवठादार जोडा");
        Add("Total Vendors", "एकूण पुरवठादार");
        Add("Active Contracts", "सक्रिय करार");
        Add("Contract Value (monthly)", "करार मूल्य (मासिक)");
        Add("Vendor List", "पुरवठादार यादी");
        Add("Contract", "करार");
        Add("Inactive", "निष्क्रिय");
        Add("Delete this vendor?", "पुरवठादार हटवायचा?");
        Add("New Vendor", "नवीन पुरवठादार");
        Add("Add New Vendor", "नवीन पुरवठादार जोडा");
        Add("Contract Amount (₹)", "करार रक्कम (₹)");

        // ---------- Notices ----------
        Add("Society notices", "सोसायटीच्या सूचना");
        Add("Add Notice", "नोटीस जोडा");
        Add("Pinned", "पिन केलेली");
        Add("Delete this notice?", "नोटीस हटवायची?");
        Add("New Notice", "नवीन नोटीस");
        Add("Title", "शीर्षक");
        Add("Content", "मजकूर");
        Add("Pinned (keep on top)", "पिन केलेली (वर ठेवा)");

        // ---------- Reports ----------
        Add("Income & Expense Summary", "उत्पन्न व खर्च सारांश");
        Add("PDF Download", "पीडीएफ डाउनलोड");
        Add("Income", "उत्पन्न");
        Add("Security Deposit (new)", "सुरक्षा ठेव (नवीन)");
        Add("Total Income", "एकूण उत्पन्न");
        Add("Staff Salary", "कर्मचारी पगार");
        Add("Water (Municipal + Tanker)", "पाणी (नगरपालिका + टँकर)");
        Add("Electricity", "वीज");
        Add("Maintenance & Repair", "देखभाल व दुरुस्ती");
        Add("Cleaning", "स्वच्छता");
        Add("Other", "इतर");
        Add("Total Expense", "एकूण खर्च");
        Add("Net Balance", "निव्वळ शिल्लक");
        Add("Net Profit", "निव्वळ नफा");
        Add("Water Tanker Pending", "पाणी टँकर प्रलंबित");
        Add("Staff Salary Pending", "कर्मचारी पगार प्रलंबित");
        Add("pending", "प्रलंबित");

        // ---------- StaffPortal ----------
        Add("Staff Portal", "कर्मचारी पोर्टल");
        Add("Today's tasks at a glance", "आजची कामे एका नजरेत");
        Add("Open Complaints", "खुल्या तक्रारी");
        Add("Visitors Inside", "आत असलेले अभ्यागत");
        Add("Today's complaints", "आजच्या तक्रारी");
        Add("View All", "सर्व बघा");
        Add("Residents' complaints", "रहिवाशांच्या तक्रारी");
        Add("Start (In Progress)", "सुरू करा (प्रगतीपथावर)");
        Add("Fixed (Closed)", "दुरुस्त झाला (बंद)");
        Add("Security gate — in/out", "सुरक्षा गेट — आत/बाहेर");

        // ---------- TenantPortal ----------
        Add("Your account has no flat linked. Please contact the Building Admin.", "तुमच्या खात्याशी फ्लॅट जोडलेला नाही. कृपया इमारत प्रशासकाशी संपर्क करा.");
        Add("Hello", "नमस्कार");
        Add("My Flat:", "माझा फ्लॅट:");
        Add("My Flat", "माझा फ्लॅट");
        Add("My Rent Paid", "माझी भाडे जमा");
        Add("months", "महिने");
        Add("Current month:", "चालू महिना:");
        Add("Paid ✓", "जमा ✓");
        Add("Pay Rent", "भाडे जमा करा");
        Add("My Complaints", "माझ्या तक्रारी");
        Add("My Flat Info", "माझी फ्लॅट माहिती");
        Add("Monthly Rent", "मासिक भाडे");
        Add("Register My Complaint", "माझी तक्रार नोंदवा");
        Add("You have no complaints yet.", "तुमची अजून एकही तक्रार नाही.");
        Add("No notices yet.", "अजून नोटिसा नाहीत.");
        Add("Txn / Receipt No. (optional)", "ट्रान्झेक्शन / पावती क्र. (ऐच्छिक)");

        // ---------- Print / Receipts / Delete ----------
        Add("Print / Save as PDF", "प्रिंट / PDF सेव्ह करा");
        Add("Rent Receipt", "भाडे पावती");
        Add("Salary Slip", "पगार पत्रक");
        Add("Salary Slip / PDF", "पगार पत्रक / PDF");
        Add("Receipt / PDF", "पावती / PDF");
        Add("My Receipt", "माझी पावती");
        Add("Receipt No.", "पावती क्र.");
        Add("Description", "तपशील");
        Add("Amount", "रक्कम");
        Add("Amount in words", "अक्षरी रक्कम");
        Add("Not Paid", "जमा नाही");
        Add("Tenant Signature", "रहिवाशाची सही");
        Add("Staff Signature", "कर्मचाऱ्याची सही");
        Add("For Sadguru Building Management", "सद्गुरू इमारत व्यवस्थापनासाठी");
        Add("This is a computer-generated receipt.", "ही संगणकाद्वारे तयार केलेली पावती आहे.");
        Add("This is a computer-generated salary slip.", "हे संगणकाद्वारे तयार केलेले पगार पत्रक आहे.");
        Add("Printed on", "प्रिंट दिनांक");
        Add("Document", "दस्तऐवज");
        Add("Delete this rent entry?", "ही भाडे नोंद काढून टाकायची?");
        Add("Delete this salary sheet?", "हे पगार पत्रक काढून टाकायचे?");
        Add("Delete this water bill?", "हे पाणी बिल काढून टाकायचे?");
        Add("Delete this tanker entry? Its expense is removed too.", "ही टँकर नोंद काढून टाकायची? त्याचा खर्चही निघून जाईल.");
        Add("Rent Billed", "आकारलेले भाडे");
        Add("cash basis", "प्रत्यक्ष जमा आधारावर");

        // ---------- Users & Access ----------
        Add("Settings", "सेटिंग्ज");
        Add("Users & Access", "वापरकर्ते व प्रवेश");
        Add("Logins for tenants and staff", "रहिवासी व कर्मचाऱ्यांचे लॉगिन");
        Add("New Login", "नवीन लॉगिन");
        Add("Edit Login", "लॉगिन बदला");
        Add("Create Login", "लॉगिन तयार करा");
        Add("All Logins", "सर्व लॉगिन");
        Add("Admins", "प्रशासक");
        Add("Staff Logins", "कर्मचारी लॉगिन");
        Add("Tenant Logins", "रहिवासी लॉगिन");
        Add("Blocked", "ब्लॉक");
        Add("Block", "ब्लॉक करा");
        Add("Unblock", "अनब्लॉक करा");
        Add("No Role", "भूमिका नाही");
        Add("Flat / Work", "फ्लॅट / काम");
        Add("Email", "ईमेल");
        Add("Full Name", "पूर्ण नाव");
        Add("Confirm Password", "पासवर्ड पुन्हा टाका");
        Add("New Password", "नवीन पासवर्ड");
        Add("Confirm New Password", "नवीन पासवर्ड पुन्हा टाका");
        Add("Reset Password", "पासवर्ड बदला");
        Add("(leave blank to keep the old one)", "(जुनाच ठेवायचा असल्यास रिकामे सोडा)");
        Add("Staff Role", "कर्मचारी भूमिका");
        Add("Select Flat", "फ्लॅट निवडा");
        Add("This email is the username for login.", "हाच ईमेल लॉगिनसाठी युझरनेम असेल.");
        Add("The tenant sees only this flat.", "रहिवाशाला फक्त हाच फ्लॅट दिसेल.");
        Add("At least 6 characters.", "किमान ६ अक्षरे.");
        Add("Delete this login?", "हे लॉगिन काढून टाकायचे?");
        Add("This login is blocked right now.", "हे लॉगिन सध्या ब्लॉक केलेले आहे.");
        Add("Blocked users stay in the list but cannot log in. The last Admin cannot be blocked or deleted.",
            "ब्लॉक केलेले वापरकर्ते यादीत राहतात पण लॉगिन करू शकत नाहीत. शेवटचा प्रशासक ब्लॉक किंवा डिलीट होत नाही.");
    }

    public static string T(string text) =>
        IsMr && Mr.TryGetValue(text, out var mr) ? mr : text;
}