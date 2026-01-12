class DayBookHistory {
  final int id;
  final String employeeName;
  final DateTime? dateTime;
  final double amount;
  final String purpose;
  final String spendBy;
  final String paymentGivenBy;
  final String paymentMode;
  final String remarks;
  final String screenshot;
  final String incomeType;

  DayBookHistory({
    required this.id,
    this.employeeName = '',
    this.dateTime,
    this.amount = 0.0,
    this.purpose = '',
    this.spendBy = '',
    this.paymentGivenBy = '',
    this.paymentMode = '',
    this.remarks = '',
    this.screenshot = '',
    this.incomeType = '',
  });

  factory DayBookHistory.fromJson(Map<String, dynamic> json) {
    return DayBookHistory(
      id: json['Id'] ?? 0,
      employeeName: json['Employee_Name'] ?? '',
      dateTime: json['Date_Time'] != null ? DateTime.tryParse(json['Date_Time']) : null,
      amount: (json['Amount'] != null) ? (json['Amount'] as num).toDouble() : 0.0,
      purpose: json['Purpose'] ?? '',
      spendBy: json['Spend_By'] ?? '',
      paymentGivenBy: json['PaymentGivenBy'] ?? '',
      paymentMode: json['PaymentMode'] ?? '',
      remarks: json['Remarks'] ?? '',
      incomeType: json['IncomeType'] ?? '',
      screenshot: json['Screenshot'] ?? '',
    );
  }

  String? getScreenshotFullUrl() {
    if (screenshot.isEmpty) return null;
    return "https://neourbanhomes.in${
        screenshot.startsWith('/') ? screenshot : '/$screenshot'
    }";
  }

  bool get isCredit => incomeType.toLowerCase() == 'credit';
  bool get isDebit => incomeType.toLowerCase() == 'debit';
}
