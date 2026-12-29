import 'admin_form.dart';
import 'admin_resource_screen.dart';

/// Option lists coming from GET /api/admin/options.
List<String> _strings(
  Map<String, dynamic> options,
  String key,
  List<String> fallback,
) {
  final raw = options[key];
  if (raw is List && raw.isNotEmpty) {
    return raw.whereType<String>().toList();
  }
  return fallback;
}

List<AdminOption> _opts(
  Map<String, dynamic> options,
  String key,
  List<String> fallback,
) => _strings(options, key, fallback).map(AdminOption.ofString).toList();

AdminResourceConfig flatConfig(Map<String, dynamic> options) =>
    AdminResourceConfig(
      title: 'Flats',
      subtitle: 'Tenant, rent and deposit details for every flat.',
      listPath: '/api/admin/flats',
      rowsKey: 'flats',
      createPath: '/api/admin/flats',
      updatePath: (id) => '/api/admin/flats/$id',
      deletePath: (id) => '/api/admin/flats/$id',
      newLabel: 'Add Flat',
      titleKey: 'flatNumber',
      titlePrefix: 'Flat ',
      statusKey: 'status',
      moneyTotalKey: 'monthlyRent',
      moneyTotalLabel: 'Monthly income',
      columns: const <AdminColumn>[
        AdminColumn('tenantName', 'Tenant'),
        AdminColumn('monthlyRent', 'Rent/month', money: true),
        AdminColumn('securityDeposit', 'Deposit', money: true),
        AdminColumn('checkInDate', 'Check-in', date: true),
        AdminColumn('dueDate', 'Rent due', date: true),
        AdminColumn('paymentQrLabel', 'Payment QR'),
        AdminColumn('phone', 'Phone'),
      ],
      fields: <AdminField>[
        const AdminField(
          key: 'flatNumber',
          label: 'Flat number',
          required: true,
          placeholder: 'e.g. 304',
        ),
        AdminField(
          key: 'flatType',
          label: 'Type',
          type: AdminFieldType.select,
          options: _opts(options, 'flatTypes', const <String>[
            '1 BHK',
            '2 BHK',
            '3 BHK',
            '4 BHK',
          ]),
        ),
        AdminField(
          key: 'status',
          label: 'Status',
          type: AdminFieldType.select,
          options: _opts(options, 'flatStatus', const <String>[
            'Active',
            'Vacant',
            'Pending',
          ]),
        ),
        const AdminField(key: 'tenantName', label: 'Tenant name'),
        const AdminField(key: 'phone', label: 'Phone'),
        const AdminField(key: 'aadharNumber', label: 'Aadhaar number'),
        const AdminField(key: 'emergencyContact', label: 'Emergency contact'),
        const AdminField(
          key: 'monthlyRent',
          label: 'Monthly rent (₹)',
          type: AdminFieldType.number,
        ),
        const AdminField(
          key: 'securityDeposit',
          label: 'Security deposit (₹)',
          type: AdminFieldType.number,
        ),
        const AdminField(
          key: 'checkInDate',
          label: 'Check-in date',
          type: AdminFieldType.date,
        ),
        const AdminField(
          key: 'leaseEndDate',
          label: 'Lease end date',
          type: AdminFieldType.date,
        ),
        const AdminField(
          key: 'dueDate',
          label: 'Rent due date',
          type: AdminFieldType.date,
          hint: 'The day is used for every month.',
        ),
        const AdminField(
          key: 'paymentQrSlot',
          label: 'Payment QR for this flat',
          type: AdminFieldType.select,
          hint: 'Auto splits the active flats half QR 1, half QR 2.',
          options: <AdminOption>[
            AdminOption('', 'Auto (half-half)'),
            AdminOption('1', 'QR 1'),
            AdminOption('2', 'QR 2'),
          ],
        ),
        const AdminField(
          key: 'members',
          label: 'Family members',
          type: AdminFieldType.number,
        ),
        const AdminField(
          key: 'notes',
          label: 'Notes',
          type: AdminFieldType.multiline,
        ),
      ],
    );

AdminResourceConfig staffConfig(Map<String, dynamic> options) =>
    AdminResourceConfig(
      title: 'Staff',
      subtitle: 'Staff, salaries and staff app logins.',
      listPath: '/api/admin/staff',
      rowsKey: 'staff',
      createPath: '/api/admin/staff',
      updatePath: (id) => '/api/admin/staff/$id',
      deletePath: (id) => '/api/admin/staff/$id',
      newLabel: 'Add Staff',
      titleKey: 'name',
      moneyTotalKey: 'monthlySalary',
      moneyTotalLabel: 'Monthly payroll',
      columns: const <AdminColumn>[
        AdminColumn('role', 'Role'),
        AdminColumn('phone', 'Phone'),
        AdminColumn('monthlySalary', 'Salary/month', money: true),
        AdminColumn('joinDate', 'Join date', date: true),
        AdminColumn('employmentType', 'Type'),
        AdminColumn('isActive', 'Working now'),
      ],
      fields: <AdminField>[
        const AdminField(key: 'name', label: 'Full name', required: true),
        AdminField(
          key: 'role',
          label: 'Staff role',
          type: AdminFieldType.select,
          options: _opts(options, 'staffRoles', const <String>[
            'Watchman',
            'Cleaner',
            'Plumber',
            'Electrician',
            'Manager',
            'Gardener',
            'Other',
          ]),
        ),
        const AdminField(key: 'phone', label: 'Phone'),
        const AdminField(key: 'aadharNumber', label: 'Aadhaar number'),
        const AdminField(
          key: 'monthlySalary',
          label: 'Monthly salary (₹)',
          type: AdminFieldType.number,
        ),
        AdminField(
          key: 'employmentType',
          label: 'Employment',
          type: AdminFieldType.select,
          options: _opts(options, 'employmentTypes', const <String>[
            'FullTime',
            'PartTime',
            'Contract',
          ]),
        ),
        const AdminField(
          key: 'joinDate',
          label: 'Join date',
          type: AdminFieldType.date,
        ),
        const AdminField(key: 'address', label: 'Address'),
        const AdminField(
          key: 'email',
          label: 'Staff app login (email)',
          hint: 'Fill with password to create a caretaker login.',
        ),
        const AdminField(
          key: 'password',
          label: 'Login password',
          type: AdminFieldType.password,
          hint: 'Needed for a new login. 8 characters or more.',
        ),
        const AdminField(
          key: 'isActive',
          label: 'Working now',
          type: AdminFieldType.checkbox,
        ),
        const AdminField(
          key: 'notes',
          label: 'Notes',
          type: AdminFieldType.multiline,
        ),
      ],
    );

AdminResourceConfig expenseConfig(Map<String, dynamic> options) =>
    AdminResourceConfig(
      title: 'Expenses',
      subtitle: 'Building expenses by month.',
      listPath: '/api/admin/expenses',
      rowsKey: 'expenses',
      createPath: '/api/admin/expenses',
      updatePath: (id) => '/api/admin/expenses/$id',
      deletePath: (id) => '/api/admin/expenses/$id',
      newLabel: 'Add Expense',
      titleKey: 'category',
      periodFilter: true,
      moneyTotalKey: 'amount',
      moneyTotalLabel: 'Total expense',
      columns: const <AdminColumn>[
        AdminColumn('expenseDate', 'Date', date: true),
        AdminColumn('description', 'Description'),
        AdminColumn('amount', 'Amount', money: true),
        AdminColumn('hasBill', 'Has bill'),
      ],
      fields: <AdminField>[
        const AdminField(
          key: 'expenseDate',
          label: 'Date',
          type: AdminFieldType.date,
          required: true,
        ),
        AdminField(
          key: 'category',
          label: 'Category',
          type: AdminFieldType.select,
          required: true,
          options: _opts(options, 'expenseCategories', const <String>[
            'Maintenance',
            'Repairs',
            'Electricity',
            'Water',
            'Cleaning',
            'Lift',
            'Security',
            'Other',
          ]),
        ),
        const AdminField(
          key: 'amount',
          label: 'Amount (₹)',
          type: AdminFieldType.number,
        ),
        const AdminField(
          key: 'description',
          label: 'Description',
          type: AdminFieldType.multiline,
        ),
        const AdminField(
          key: 'hasBill',
          label: 'Has bill',
          type: AdminFieldType.checkbox,
        ),
        const AdminField(
          key: 'notes',
          label: 'Notes',
          type: AdminFieldType.multiline,
        ),
      ],
    );

AdminResourceConfig parkingResource() => AdminResourceConfig(
  title: 'Parking',
  subtitle: 'Slot allocation and vehicle log.',
  listPath: '/api/admin/parking',
  rowsKey: 'parking',
  createPath: '/api/admin/parking',
  updatePath: (id) => '/api/admin/parking/$id',
  deletePath: (id) => '/api/admin/parking/$id',
  newLabel: 'Add Slot',
  titleKey: 'slotNumber',
  titlePrefix: 'Slot ',
  moneyTotalKey: 'monthlyCharge',
  moneyTotalLabel: 'Monthly income',
  statusOf: (row) =>
      ('${row['vehicleNumber'] ?? ''}'.isNotEmpty ||
          '${row['ownerName'] ?? ''}'.isNotEmpty)
      ? 'Occupied'
      : 'Available',
  columns: const <AdminColumn>[
    AdminColumn('location', 'Location'),
    AdminColumn('vehicleNumber', 'Vehicle no.'),
    AdminColumn('ownerName', 'Owner'),
    AdminColumn('flatNumber', 'Flat'),
    AdminColumn('monthlyCharge', 'Charge', money: true),
    AdminColumn('allocatedDate', 'Allocated', date: true),
  ],
  fields: const <AdminField>[
    AdminField(
      key: 'slotNumber',
      label: 'Slot number',
      required: true,
      placeholder: 'P-01',
    ),
    AdminField(key: 'location', label: 'Location'),
    AdminField(key: 'vehicleNumber', label: 'Vehicle number'),
    AdminField(key: 'ownerName', label: 'Owner name'),
    AdminField(key: 'flatNumber', label: 'Flat number'),
    AdminField(
      key: 'monthlyCharge',
      label: 'Monthly charge (₹)',
      type: AdminFieldType.number,
    ),
    AdminField(
      key: 'allocatedDate',
      label: 'Allocated date',
      type: AdminFieldType.date,
    ),
  ],
);

AdminResourceConfig vendorConfig() => AdminResourceConfig(
  title: 'Vendors',
  subtitle: 'Contractors and suppliers.',
  listPath: '/api/admin/vendors',
  rowsKey: 'vendors',
  createPath: '/api/admin/vendors',
  updatePath: (id) => '/api/admin/vendors/$id',
  deletePath: (id) => '/api/admin/vendors/$id',
  newLabel: 'Add Vendor',
  titleKey: 'name',
  moneyTotalKey: 'contractAmount',
  moneyTotalLabel: 'Contract value',
  statusOf: (row) => row['isActive'] == true ? 'Active' : 'Inactive',
  columns: const <AdminColumn>[
    AdminColumn('category', 'Category'),
    AdminColumn('phone', 'Phone'),
    AdminColumn('contractAmount', 'Amount', money: true),
    AdminColumn('contractStart', 'Start', date: true),
    AdminColumn('contractEnd', 'End', date: true),
    AdminColumn('isActive', 'Active'),
  ],
  fields: const <AdminField>[
    AdminField(key: 'name', label: 'Vendor name', required: true),
    AdminField(
      key: 'category',
      label: 'Category',
      placeholder: 'Lift, cleaning, water...',
    ),
    AdminField(key: 'phone', label: 'Phone'),
    AdminField(
      key: 'contractAmount',
      label: 'Contract amount (₹)',
      type: AdminFieldType.number,
    ),
    AdminField(
      key: 'contractStart',
      label: 'Contract start',
      type: AdminFieldType.date,
    ),
    AdminField(
      key: 'contractEnd',
      label: 'Contract end',
      type: AdminFieldType.date,
    ),
    AdminField(
      key: 'description',
      label: 'Description',
      type: AdminFieldType.multiline,
    ),
    AdminField(key: 'isActive', label: 'Active', type: AdminFieldType.checkbox),
  ],
);

AdminResourceConfig waterBillConfig() => AdminResourceConfig(
  title: 'Water Bills',
  subtitle: 'Monthly municipal water bills.',
  listPath: '/api/admin/water-bills',
  rowsKey: 'waterBills',
  createPath: '/api/admin/water-bills',
  updatePath: (id) => '/api/admin/water-bills/$id',
  deletePath: (id) => '/api/admin/water-bills/$id',
  newLabel: 'Add Bill',
  titleKey: 'month',
  statusKey: 'status',
  moneyTotalKey: 'amount',
  moneyTotalLabel: 'Bills total',
  columns: const <AdminColumn>[
    AdminColumn('units', 'Units'),
    AdminColumn('amount', 'Amount', money: true),
    AdminColumn('dueDate', 'Due date', date: true),
  ],
  fields: const <AdminField>[
    AdminField(
      key: 'month',
      label: 'Month',
      required: true,
      placeholder: 'YYYY-MM, e.g. 2026-12',
      hint: 'Empty uses the current month.',
    ),
    AdminField(key: 'units', label: 'Units', type: AdminFieldType.number),
    AdminField(key: 'amount', label: 'Amount (₹)', type: AdminFieldType.number),
    AdminField(key: 'dueDate', label: 'Due date', type: AdminFieldType.date),
    AdminField(
      key: 'status',
      label: 'Status',
      type: AdminFieldType.select,
      options: <AdminOption>[
        AdminOption('Paid', 'Paid'),
        AdminOption('Pending', 'Pending'),
      ],
    ),
  ],
);

AdminResourceConfig tankerConfig() => AdminResourceConfig(
  title: 'Water Tankers',
  subtitle: 'Tanker purchases for the building.',
  listPath: '/api/admin/tankers',
  rowsKey: 'tankers',
  createPath: '/api/admin/tankers',
  deletePath: (id) => '/api/admin/tankers/$id',
  newLabel: 'Add Tanker',
  titleKey: 'supplierName',
  moneyTotalKey: 'amount',
  moneyTotalLabel: 'Tanker expense',
  sumKey: 'tankerSize',
  sumLabel: 'Total litres',
  columns: const <AdminColumn>[
    AdminColumn('entryDate', 'Date', date: true),
    AdminColumn('tankerSize', 'Size (litres)'),
    AdminColumn('driverName', 'Driver'),
    AdminColumn('amount', 'Amount', money: true),
    AdminColumn('paymentStatus', 'Payment'),
  ],
  fields: const <AdminField>[
    AdminField(key: 'entryDate', label: 'Date', type: AdminFieldType.date),
    AdminField(
      key: 'tankerSize',
      label: 'Tanker size (litres)',
      type: AdminFieldType.number,
    ),
    AdminField(key: 'amount', label: 'Amount (₹)', type: AdminFieldType.number),
    AdminField(key: 'supplierName', label: 'Supplier name'),
    AdminField(key: 'driverName', label: 'Driver name'),
    AdminField(
      key: 'paymentStatus',
      label: 'Payment status',
      type: AdminFieldType.select,
      options: <AdminOption>[
        AdminOption('Pending', 'Pending'),
        AdminOption('Paid', 'Paid'),
      ],
    ),
  ],
);
