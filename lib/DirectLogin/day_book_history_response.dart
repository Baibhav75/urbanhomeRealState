import '/Model/add_history_screen.dart';

class DayBookHistoryResponse {
  final List<DayBookHistory> data;
  final double totalCredit;
  final double totalDebit;
  final double totalExpense;

  DayBookHistoryResponse({
    required this.data,
    required this.totalCredit,
    required this.totalDebit,
    required this.totalExpense,
  });

  factory DayBookHistoryResponse.fromJson(Map<String, dynamic> json) {
    final List<dynamic> dataList = json['data'] ?? [];
    final List<DayBookHistory> historyList =
    dataList.map((item) => DayBookHistory.fromJson(item)).toList();

    return DayBookHistoryResponse(
      data: historyList,
      totalCredit: (json['TotalCredit'] ?? 0).toDouble(),
      totalDebit: (json['TotalDebit'] ?? 0).toDouble(),
      totalExpense: (json['TotalExpense'] ?? 0).toDouble(),
    );
  }
}
