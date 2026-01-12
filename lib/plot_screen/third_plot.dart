import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';
import '../Model/associate_model.dart';
import 'plot_refresh_notifier.dart';
import '../service/associate_list_service.dart';
import '../service/auth_manager.dart';

enum AreaUnit { sqYds, sqFt }
enum BookingStatus { available, pending, booked, sellout }

class PlotInfo {
  final String id;
  String area;
  AreaUnit areaUnit;
  double fare;
  double _receivingAmount = 0;
  double totalAmount = 0;
  double pendingAmount = 0;
  String clientName = '';
  String? photoPath;
  double bookedArea = 0;
  String projectName;
  double purchasePrice = 0;
  String paidThrough = 'Online Transfer';
  DateTime bookingDate;
  String bookedByDealer = '';
  String customerPhone = '';
  String dealerPhone = '';
  bool status = true;
  BookingStatus bookingStatus = BookingStatus.available;
  String plotType;

  PlotInfo({
    required this.id,
    required this.area,
    this.areaUnit = AreaUnit.sqYds,
    required this.fare,
    double receivingAmount = 0,
    this.totalAmount = 0,
    this.pendingAmount = 0,
    this.clientName = '',
    this.photoPath,
    this.bookedArea = 0,
    required this.projectName,
    this.purchasePrice = 0,
    this.paidThrough = 'Online Transfer',
    DateTime? bookingDate,
    this.bookedByDealer = '',
    this.customerPhone = '',
    this.dealerPhone = '',
    this.status = true,
    this.bookingStatus = BookingStatus.available,
    required this.plotType,
  })  : bookingDate = bookingDate ?? DateTime.now(),
        _receivingAmount = receivingAmount {
    _updateAmounts();
  }

  factory PlotInfo.clone(PlotInfo other) {
    return PlotInfo(
      id: other.id,
      area: other.area,
      areaUnit: other.areaUnit,
      fare: other.fare,
      receivingAmount: other._receivingAmount,
      totalAmount: other.totalAmount,
      pendingAmount: other.pendingAmount,
      clientName: other.clientName,
      photoPath: other.photoPath,
      bookedArea: other.bookedArea,
      projectName: other.projectName,
      purchasePrice: other.purchasePrice,
      paidThrough: other.paidThrough,
      bookingDate: other.bookingDate,
      bookedByDealer: other.bookedByDealer,
      customerPhone: other.customerPhone,
      dealerPhone: other.dealerPhone,
      status: other.status,
      bookingStatus: other.bookingStatus,
      plotType: other.plotType,
    );
  }

  double get receivingAmount => _receivingAmount;
  set receivingAmount(double value) {
    _receivingAmount = value;
    pendingAmount = totalAmount - value;
  }

  double get paidAmount => receivingAmount;

  void _updateAmounts() {
    final bookedInYds = _convertToYards(bookedArea, areaUnit);
    totalAmount = fare * bookedInYds;
    pendingAmount = totalAmount - _receivingAmount;
    purchasePrice = fare;
  }

  double _convertToYards(double value, AreaUnit unit) {
    return unit == AreaUnit.sqFt ? value / 9.0 : value;
  }

  double _parseArea(String area, AreaUnit unit) {
    if (area.isEmpty) return 0.0;
    final cleaned = area.replaceAll(RegExp(r'[a-zA-Z]'), '').replaceAll(RegExp(r'[^0-9.]'), '');
    final value = double.tryParse(cleaned);
    return value == null ? 0.0 : (unit == AreaUnit.sqFt ? value / 9.0 : value);
  }

  double get totalAreaValue => _parseArea(area, areaUnit);
  double get remainingArea => totalAreaValue - _convertToYards(bookedArea, areaUnit);
  double get bookedPercentage => totalAreaValue > 0 ? _convertToYards(bookedArea, areaUnit) / totalAreaValue : 0;
  double get paidPercentage => totalAmount > 0 ? (receivingAmount / totalAmount) * 100 : 0;

  void updateCalculations({double? newFare, double? newBookedArea, AreaUnit? newUnit}) {
    if (newFare != null) fare = newFare;
    if (newBookedArea != null) bookedArea = newBookedArea;
    if (newUnit != null) areaUnit = newUnit;
    _updateAmounts();
  }

  Color get color {
    switch (bookingStatus) {
      case BookingStatus.available:
        return Colors.green.shade300;
      case BookingStatus.pending:
        if (paidPercentage < 50) return Colors.red.shade300;
        if (paidPercentage >= 50 && paidPercentage < 100) return Colors.yellow.shade300;
        return Colors.grey.shade400;
      case BookingStatus.booked:
        return Colors.blue.shade300;
      case BookingStatus.sellout:
        return Colors.grey.shade400;
    }
    return Colors.green.shade300;
  }


  String get statusText {
    switch (bookingStatus) {
      case BookingStatus.available:
        return "Available";
      case BookingStatus.pending:
        if (paidPercentage < 50) return "Pending (<50%)";
        if (paidPercentage >= 50 && paidPercentage < 100) return "Pending (≥50%)";
        return "Sold Out";
      case BookingStatus.booked:
        return "Booked";
      case BookingStatus.sellout:
        return "Sold Out";
    }
    return "Available";
  }

  Map<String, dynamic> toJson() {
    final totalAreaValue = _parseArea(area, areaUnit);
    final bookedAreaInYds = _convertToYards(bookedArea, areaUnit);
    final remaining = (totalAreaValue - bookedAreaInYds).toStringAsFixed(1);

    String screenshot = photoPath ?? '';
    if (photoPath != null && File(photoPath!).existsSync()) {
      final bytes = File(photoPath!).readAsBytesSync();
      screenshot = base64Encode(bytes);
    }

    String statusStr;
    switch (bookingStatus) {
      case BookingStatus.available: statusStr = 'available'; break;
      case BookingStatus.pending:   statusStr = 'pending';   break;
      case BookingStatus.booked:    statusStr = 'booked';    break;
      case BookingStatus.sellout:   statusStr = 'sellout';   break;
    }

    return {
      'Project_Name': projectName,
      'Purchase_price': fare.toStringAsFixed(0),
      'Receiving_Amount': receivingAmount,
      'Pending_Amount': pendingAmount,
      'Paid_Through': paidThrough,
      'Booked_ByDealer': bookedByDealer,
      'Customer_Name': clientName,
      'Customer_Phn_Number': customerPhone,
      'Dealer_Phn_Number': dealerPhone,
      'Bookingdate': bookingDate.toIso8601String().split('T')[0],
      'Status': status,
      'Plot_Number': id,
      'Total_Area': totalAreaValue.toStringAsFixed(1),
      'Booking_Area': bookedAreaInYds.toStringAsFixed(1),
      'Screenshot': screenshot,
      'Total_Amount': totalAmount.toInt(),
      'Booking_Status': statusStr,
      'Plot_Type': plotType,
      'Remaining_Area': remaining,
    };
  }

  factory PlotInfo.fromJson(Map<String, dynamic> json) {
    final areaStr = json['Total_Area']?.toString() ?? '0';
    final unitStr = json['Area_Unit']?.toString() ?? 'Sq.Yds';
    final areaUnit = unitStr.contains('sq ft') ? AreaUnit.sqFt : AreaUnit.sqYds;

    final totalAreaValue = double.tryParse(areaStr) ?? 0;
    final bookedAreaValue = double.tryParse(json['Booking_Area']?.toString() ?? '0') ?? 0;
    final area = '$totalAreaValue ${areaUnit == AreaUnit.sqYds ? 'Sq.Yds' : 'sq ft'}';

    final fare = double.tryParse(json['Purchase_price']?.toString() ?? '0') ?? 0.0;
    final receiving = double.tryParse(json['Receiving_Amount']?.toString() ?? '0') ?? 0.0;
    final totalAmount = fare * bookedAreaValue;

    final statusString = (json['Booking_Status'] as String?)?.toLowerCase();
    BookingStatus bookingStatus;
    switch (statusString) {
      case 'pending': bookingStatus = BookingStatus.pending; break;
      case 'booked':  bookingStatus = BookingStatus.booked;  break;
      case 'sellout': bookingStatus = BookingStatus.sellout; break;
      default:        bookingStatus = BookingStatus.available;
    }

    return PlotInfo(
      id: json['Plot_Number']?.toString() ?? '',
      area: area,
      areaUnit: areaUnit,
      fare: fare,
      receivingAmount: receiving,
      totalAmount: totalAmount,
      pendingAmount: totalAmount - receiving,
      clientName: json['Customer_Name']?.toString() ?? '',
      photoPath: json['Screenshot']?.toString(),
      bookedArea: areaUnit == AreaUnit.sqFt ? bookedAreaValue * 9 : bookedAreaValue,
      projectName: json['Project_Name']?.toString() ?? 'Unknown',
      purchasePrice: fare,
      paidThrough: json['Paid_Through']?.toString() ?? 'Online Transfer',
      bookingDate: DateTime.tryParse(json['Bookingdate']?.toString() ?? '') ?? DateTime.now(),
      bookedByDealer: json['Booked_ByDealer']?.toString() ?? '',
      customerPhone: json['Customer_Phn_Number']?.toString() ?? '',
      dealerPhone: json['Dealer_Phn_Number']?.toString() ?? '',
      status: json['Status'] is bool ? json['Status'] as bool : true,
      bookingStatus: bookingStatus,
      plotType: json['Plot_Type']?.toString() ?? 'Unknown',
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}

class PlotScreent extends StatefulWidget {
  const PlotScreent({Key? key}) : super(key: key);

  @override
  State<PlotScreent> createState() => _PlotScreentState();
}

class _PlotScreentState extends State<PlotScreent> {
  final TransformationController _transformationController = TransformationController();
  late Map<String, PlotInfo> plots;
  bool _isLoading = false;
  String? _errorMessage;
  final String projectName = 'Prime City';
  late final VoidCallback _plotRefreshListener;

  @override
  void initState() {
    super.initState();
    plots = {};
    _initializeDefaultPlots();
    _fetchPlotData();

    _plotRefreshListener = () {
      if (mounted) _fetchPlotData();
    };
    PlotRefreshNotifier.instance.addListener(_plotRefreshListener);
  }

  void _initializeDefaultPlots() {
    // Add all plot IDs with default available state and correct area size
    final List<String> allPlots = [
      '1', '4', '5', '6', '7', '8', '11', '15', '16', '18', '19',
      '21', '26', '28', '29', '31', '32', '36', '41', '42', '44',
      '45', '46', '50', '56', '57', '58', '59', '61'
    ];

    for (var id in allPlots) {
      // Top row plots are 50 Sq.Yds, others are 100 Sq.Yds
      final bool isTopRow = ['61', '46', '41', '36', '31', '26', '21', '16', '11', '6', '1'].contains(id);
      final String area = isTopRow ? '50 Sq.Yds' : '100 Sq.Yds';

      plots[id] = PlotInfo(
        id: id,
        area: area,
        fare: 0,
        projectName: projectName,
        plotType: 'Prime City',
        bookingStatus: BookingStatus.available, // Explicitly set to available → Green
      );
    }
  }

  Future<void> _fetchPlotData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await Future.wait([
        _fetchPending(),
        _fetchBooked(),
        _fetchSellout(),
      ]);
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to fetch plot data: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchPending() async {
    try {
      final response = await http.get(Uri.parse('https://neourbanhomes.in/Api/PendingBooking?Project_Name=$projectName'));
      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        final List<dynamic> data = jsonData['data1'] ?? [];
        for (var item in data) {
          final plot = PlotInfo.fromJson(item);
          if (plots.containsKey(plot.id) && item['Project_Name'] == projectName) {
            final currentStatus = plots[plot.id]!.bookingStatus;
            if (currentStatus == BookingStatus.available) {
              plots[plot.id] = plot;
            }
          }
        }
      } else {
        throw Exception('PendingBooking API returned status ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching pending bookings: $e');
      throw e;
    }
  }

  Future<void> _fetchBooked() async {
    try {
      final response = await http.get(Uri.parse('https://neourbanhomes.in/Api/BookedPlot?Project_Name=$projectName'));
      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        final List<dynamic> data = jsonData['data1'] ?? [];
        for (var item in data) {
          final plot = PlotInfo.fromJson(item);
          if (plots.containsKey(plot.id) && item['Project_Name'] == projectName) {
            final currentStatus = plots[plot.id]!.bookingStatus;
            if (currentStatus == BookingStatus.available || currentStatus == BookingStatus.pending) {
              plots[plot.id] = plot;
            }
          }
        }
      } else {
        throw Exception('BookedPlot API returned status ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching booked plots: $e');
      throw e;
    }
  }

  Future<void> _fetchSellout() async {
    try {
      final response = await http.get(Uri.parse('https://neourbanhomes.in/Api/SelloutPlot?Project_Name=$projectName'));
      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        final List<dynamic> data = jsonData['data1'] ?? [];
        for (var item in data) {
          final plot = PlotInfo.fromJson(item);
          if (plots.containsKey(plot.id) && item['Project_Name'] == projectName) {
            plots[plot.id] = plot;
          }
        }
      } else {
        throw Exception('SelloutPlot API returned status ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching sellout plots: $e');
      throw e;
    }
  }

  void _showBookingDialog(String plotId) {
    if (!plots.containsKey(plotId)) {
      print('Plot ID $plotId not found');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Plot not found!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final plot = plots[plotId]!;

    if (plot.bookingStatus == BookingStatus.booked || plot.bookingStatus == BookingStatus.sellout) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Plot $plotId is already ${plot.statusText.toLowerCase()}'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => BookingDialog(
        plot: PlotInfo.clone(plots[plotId]!),
        onSave: (updatedPlot) {
          setState(() {
            plots[plotId] = updatedPlot;
            print('Updated plot $plotId: ${updatedPlot.toJson()}');
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.green,
        elevation: 0,
        title: const Text('Prime City', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _fetchPlotData)],
      ),
      body: Stack(
        children: [
          if (_isLoading) const Center(child: CircularProgressIndicator()),
          if (_errorMessage != null)
            Center(child: Text(_errorMessage!, style: const TextStyle(color: Colors.red))),
          if (!_isLoading && _errorMessage == null)
            InteractiveViewer(
              transformationController: _transformationController,
              minScale: 0.5,
              maxScale: 4.0,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Text("FUTURE EXTENDED", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                  ),
                  const Align(
                    alignment: Alignment.topRight,
                    child: Padding(padding: EdgeInsets.only(right: 12), child: Icon(Icons.navigation, size: 24)),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 30,
                    color: Colors.black,
                    alignment: Alignment.center,
                    child: const Text("25' Wide Main Road", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            _buildRow([
                              _plot("50", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("58", "100 Sq.Yds"),
                              _plot("59", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("42", "100 Sq.Yds"),
                              _plot("41", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("29", "100 Sq.Yds"),
                              _plot("28", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("16", "100 Sq.Yds"),
                              _plot("14", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("5", "100 Sq.Yds"),
                              _plot("4", "100 Sq.Yds"),
                              _roadV("20' Road"),
                            ]),

                            _buildRow([
                              _plot("50", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("57", "100 Sq.Yds"),
                              _plot("56", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("45", "100 Sq.Yds"),
                              _plot("44", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("32", "100 Sq.Yds"),
                              _plot("31", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("19", "100 Sq.Yds"),
                              _plot("18", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("8", "100 Sq.Yds"),
                              _plot("2", "100 Sq.Yds"),
                              _roadV("20' Road"),
                            ]),

                            _buildRow([
                              _plot("50", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("58", "100 Sq.Yds"),
                              _plot("59", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("42", "100 Sq.Yds"),
                              _plot("41", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("29", "100 Sq.Yds"),
                              _plot("28", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("16", "100 Sq.Yds"),
                              _plot("13", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("6", "100 Sq.Yds"),
                              _plot("4", "100 Sq.Yds"),
                              _roadV("20' Road"),
                            ]),

                            _buildRow([
                              _plot("50", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("58", "100 Sq.Yds"),
                              _plot("59", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("42", "100 Sq.Yds"),
                              _plot("41", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("29", "100 Sq.Yds"),
                              _plot("28", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("16", "100 Sq.Yds"),
                              _plot("11", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("7", "100 Sq.Yds"),
                              _plot("3", "100 Sq.Yds"),
                              _roadV("20' Road"),
                            ]),



                            _buildRow([
                              _plot("50", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("57", "100 Sq.Yds"),
                              _plot("56", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("45", "100 Sq.Yds"),
                              _plot("44", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("32", "100 Sq.Yds"),
                              _plot("31", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("19", "100 Sq.Yds"),
                              _plot("18", "100 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("8", "100 Sq.Yds"),
                              _plot("2", "100 Sq.Yds"),
                              _roadV("20' Road"),
                            ]),

                            _buildRow([
                              _plot("61", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("46", "50 Sq.Yds"),
                              _plot("41", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("36", "50 Sq.Yds"),
                              _plot("31", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("26", "50 Sq.Yds"),
                              _plot("21", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("16", "50 Sq.Yds"),
                              _plot("10", "50 Sq.Yds"),
                              _roadV("20' Road"),
                              _plot("9", "50 Sq.Yds"),
                              _plot("1", "50 Sq.Yds"),
                              _roadV("20' Road"),
                            ]),


                            const SizedBox(height: 20),
                            const Text(
                              "Prime city",
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green, letterSpacing: 1.0),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _transformationController.value = Matrix4.identity(),
        child: const Icon(Icons.fit_screen),
      ),
    );
  }

  Widget _buildRow(List<Widget> children) => Row(mainAxisAlignment: MainAxisAlignment.center, children: children);

  Widget _plot(String id, String size) {
    final plot = plots[id] ?? PlotInfo(
      id: id,
      area: size,
      fare: 0,
      projectName: projectName,
      plotType: 'Prime City',
      bookingStatus: BookingStatus.available, // Fallback → always green if not found
    );
    final bool isAvailable = plot.bookingStatus == BookingStatus.available;

    return GestureDetector(
      onTap: isAvailable ? () => _showBookingDialog(id) : null,
      child: Container(
        width: 50,
        height: 70,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: plot.color,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3, offset: Offset(1, 2))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(id, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 4),
            Text(size, style: const TextStyle(fontSize: 9, color: Colors.white), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _roadV(String text) {
    return RotatedBox(
      quarterTurns: 3,
      child: Container(
        width: 70,
        height: 20,
        color: Colors.black,
        alignment: Alignment.center,
        child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
      ),
    );
  }

  @override
  void dispose() {
    PlotRefreshNotifier.instance.removeListener(_plotRefreshListener);
    _transformationController.dispose();
    super.dispose();
  }
}

class BookingDialog extends StatefulWidget {
  final PlotInfo plot;
  final Function(PlotInfo) onSave;

  const BookingDialog({Key? key, required this.plot, required this.onSave}) : super(key: key);

  @override
  State<BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<BookingDialog> {
  late TextEditingController _clientController;
  late TextEditingController _areaController;
  late TextEditingController _bookedAreaController;
  late TextEditingController _remainingAreaController;
  late TextEditingController _purchasePriceController;
  late TextEditingController _receivingController;
  late TextEditingController _projectController;
  late TextEditingController _pendingController;
  late TextEditingController _paidThroughController;
  late TextEditingController _bookedByController;
  late TextEditingController _customerPhoneController;
  late TextEditingController _dealerPhoneController;
  late TextEditingController _bookingDateController;
  late TextEditingController _plotTypeController;
  late TextEditingController _commissionController;

  bool _status = true;
  File? _uploadedPhoto;
  AreaUnit _areaUnit = AreaUnit.sqYds;
  bool _isLoading = false;
  bool _isSubmitEnabled = true;
  String? _lastErrorMessage;
  final ImagePicker _picker = ImagePicker();
  final _formKey = GlobalKey<FormState>();
  double _totalAmount = 0;

  final List<String> _paidThroughOptions = ['Cash', 'Online Transfer', 'Cheque','RTGS','NEFT'];
  String _selectedPaidThrough = 'Online Transfer';
  final AssociateService _associateService = AssociateService();
  List<Associate> _associates = [];
  bool _isLoadingAssociates = false;
  Associate? _selectedAssociate;
  double _selectedCommissionRate = 0;
  double _calculatedCommissionAmount = 0;

  String? _userRole;

  @override
  void initState() {
    super.initState();
    _commissionController = TextEditingController(text: '0');
    _initializeControllers();
    _loadUserDataAndAssociates();
  }

  void _initializeControllers() {
    final totalArea = widget.plot.totalAreaValue;

    _clientController = TextEditingController(text: widget.plot.clientName);
    _areaController = TextEditingController(text: totalArea.toStringAsFixed(0));
    _bookedAreaController = TextEditingController(text: widget.plot.bookedArea.toStringAsFixed(0));
    _remainingAreaController = TextEditingController(
      text: (totalArea - widget.plot.bookedArea).toStringAsFixed(0),
    );
    _purchasePriceController = TextEditingController(text: widget.plot.fare.toStringAsFixed(0));
    _receivingController = TextEditingController(text: widget.plot.paidAmount.toStringAsFixed(0));
    _projectController = TextEditingController(text: widget.plot.projectName);
    _pendingController = TextEditingController(text: widget.plot.pendingAmount.toStringAsFixed(0));
    _paidThroughController = TextEditingController(text: widget.plot.paidThrough);
    _bookedByController = TextEditingController(text: widget.plot.bookedByDealer);
    _customerPhoneController = TextEditingController(text: widget.plot.customerPhone);
    _dealerPhoneController = TextEditingController(text: widget.plot.dealerPhone);
    _bookingDateController = TextEditingController(
      text: widget.plot.bookingDate.toIso8601String().split('T')[0],
    );
    _plotTypeController = TextEditingController(text: widget.plot.plotType);
    _status = widget.plot.status;
    _areaUnit = widget.plot.areaUnit;
    _selectedPaidThrough = widget.plot.paidThrough.isNotEmpty ? widget.plot.paidThrough : 'Online Transfer';

    _updateTotalAmount();
  }

  Future<void> _loadUserDataAndAssociates() async {
    await _loadUserData();
    await _fetchAssociates();
  }

  Future<void> _loadUserData() async {
    try {
      final session = await AuthManager.getCurrentSession();
      if (session != null) {
        _userRole = (session.userRole ?? '').toLowerCase();

        if (session.userName != null && session.userName!.isNotEmpty) {
          _bookedByController.text = session.userName!;
        }
        if (session.userMobile != null && session.userMobile!.isNotEmpty) {
          _dealerPhoneController.text = session.userMobile!;
        }
        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  Future<void> _fetchAssociates() async {
    if (_isLoadingAssociates) return;
    setState(() => _isLoadingAssociates = true);

    try {
      final associates = await _associateService.fetchAssociates();

      if (_userRole == 'associate') {
        final session = await AuthManager.getCurrentSession();
        if (session != null) {
          final currentPhone = session.userMobile;
          final currentName = session.userName;

          final matching = associates.where((a) =>
          a.phone == currentPhone ||
              (currentName != null && a.fullName.toLowerCase() == currentName.toLowerCase())
          ).toList();

          setState(() {
            _associates = matching;
            if (matching.isNotEmpty) {
              _selectedAssociate = matching.first;
              _bookedByController.text = _selectedAssociate!.fullName;
              _dealerPhoneController.text = _selectedAssociate!.phone;
              _selectedCommissionRate = _determineCommissionRate(_selectedAssociate!, _projectController.text);
              _commissionController.text = _selectedCommissionRate.toStringAsFixed(0); // Show rate
            }
          });
        } else {
          setState(() {
            _associates = [];
          });
        }
      } else {
        setState(() {
          _associates = associates;
        });
      }
    } catch (e) {
      print('Error fetching associates: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingAssociates = false);
      }
    }
  }

  void _updateRemainingArea() {
    final total = double.tryParse(_areaController.text) ?? 0;
    final booked = double.tryParse(_bookedAreaController.text) ?? 0;
    final unitFactor = _areaUnit == AreaUnit.sqFt ? 1 / 9.0 : 1.0;
    final totalInYds = total * unitFactor;
    final remaining = totalInYds - booked;

    setState(() {
      _remainingAreaController.text = remaining.toStringAsFixed(0);
      _areaController.text = total.toStringAsFixed(0);
    });
  }

  void _updateTotalAmount({bool updateCommission = true}) {
    final purchasePrice = double.tryParse(_purchasePriceController.text) ?? 0;
    final bookedArea = double.tryParse(_bookedAreaController.text) ?? 0;
    final unitFactor = _areaUnit == AreaUnit.sqFt ? 1 / 9.0 : 1.0;
    final bookedInYds = bookedArea * unitFactor;

    final total = purchasePrice * bookedInYds;
    final receiving = double.tryParse(_receivingController.text) ?? 0;
    final pendingText = (total - receiving).toStringAsFixed(0);

    double commissionAmount = _calculatedCommissionAmount;
    if (updateCommission && _selectedAssociate != null) {
      final netRate = purchasePrice - _selectedCommissionRate;
      commissionAmount = netRate * bookedArea;
      if (commissionAmount < 0) commissionAmount = 0;
    }

    setState(() {
      _totalAmount = total;
      _pendingController.text = pendingText;
      if (updateCommission) {
        _calculatedCommissionAmount = commissionAmount;
        _commissionController.text = _selectedCommissionRate.toStringAsFixed(0); // Always update rate field
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image == null) return;
      final fileSize = await File(image.path).length();
      if (fileSize > 5 * 1024 * 1024) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image size exceeds 5MB'), backgroundColor: Colors.red),
        );
        return;
      }
      setState(() => _uploadedPhoto = File(image.path));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _bookingDateController.text = picked.toIso8601String().split('T')[0];
      });
    }
  }

  Future<http.Response> _submitBookingAPI(PlotInfo plot) async {
    print('=== DEBUG: Starting API Submit ===');

    if (!mounted) return Future.error('Widget disposed before API started');

    setState(() {
      _isLoading = true;
      _isSubmitEnabled = false;
      _lastErrorMessage = null;
    });

    final url = Uri.parse('https://neourbanhomes.in/api/booking/add');
    final body = plot.toJson();
    print('DEBUG: URL = $url');
    print('DEBUG: Payload = ${jsonEncode(body)}');

    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) {
        throw Exception('No internet connection');
      }
    } catch (e) {
      print('DEBUG: Connectivity Error: $e');
      if (!mounted) return Future.error(e);
      setState(() {
        _lastErrorMessage = e.toString();
        _isLoading = false;
        _isSubmitEnabled = true;
      });
      rethrow;
    }

    final jsonBody = jsonEncode(body);

    for (int i = 1; i <= 3; i++) {
      try {
        final response = await http
            .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonBody,
        )
            .timeout(const Duration(seconds: 30));

        print('DEBUG: Response code: ${response.statusCode}');
        print('DEBUG: Response body: ${response.body}');

        if (response.statusCode == 200 || response.statusCode == 201) {
          final respJson = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};

          final successMessage = (respJson['message'] ??
              respJson['Message'] ??
              'Booking saved!')
              .toString();
          final remainingArea =
          respJson['remaining_area'] != null ? respJson['remaining_area'] : null;

          if (!mounted) return response;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                remainingArea != null
                    ? '$successMessage (Remaining: $remainingArea)'
                    : successMessage,
              ),
              backgroundColor: Colors.green,
            ),
          );
          setState(() {
            _isLoading = false;
            _isSubmitEnabled = true;
          });
          Navigator.of(context).pop();
          return response;
        } else {
          final respJson = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};
          final error = (respJson['message'] ??
              respJson['Message'] ??
              'Server error: ${response.statusCode}')
              .toString();
          if (!mounted) return Future.error(error);
          setState(() => _lastErrorMessage = error);
          print('DEBUG: Server returned error: $error');

          if (i == 3) {
            setState(() {
              _isLoading = false;
              _isSubmitEnabled = true;
            });
            return response;
          }

          await Future.delayed(Duration(seconds: i * 2));
        }
      } catch (e) {
        print('DEBUG: Exception in attempt $i -> $e');
        if (i == 3) {
          if (!mounted) return Future.error(e);
          setState(() {
            _isLoading = false;
            _isSubmitEnabled = true;
          });
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Error: $e')));
          rethrow;
        }
        await Future.delayed(Duration(seconds: i * 2));
      }
    }

    if (!mounted) return Future.error('Failed after 3 attempts');
    setState(() {
      _isLoading = false;
      _isSubmitEnabled = true;
    });
    throw Exception('Failed after 3 attempts');
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    IconData? icon,
    TextInputType? keyboardType,
    String? hintText,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        readOnly: readOnly,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          prefixIcon: icon != null ? Icon(icon) : null,
          hintText: hintText,
        ),
        validator: validator,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildAssociateDropdown() {
    final bool isAssociate = _userRole == 'associate';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<Associate>(
        value: _selectedAssociate,
        decoration: const InputDecoration(
          labelText: 'Select Associate',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.person_search),
        ),
        items: _associates
            .map((associate) => DropdownMenuItem(
          value: associate,
          child: Text(associate.fullName),
        ))
            .toList(),
        onChanged: _isLoadingAssociates || isAssociate ? null : _selectAssociate,
        hint: Text(_isLoadingAssociates
            ? 'Loading associates...'
            : isAssociate
            ? 'Your Associate (Fixed)'
            : 'Select Associate'),
        disabledHint: _selectedAssociate != null ? Text(_selectedAssociate!.fullName) : null,
      ),
    );
  }

  void _selectAssociate(Associate? associate) {
    setState(() {
      _selectedAssociate = associate;
      if (associate != null) {
        _bookedByController.text = associate.fullName;
        _dealerPhoneController.text = associate.phone;
        _selectedCommissionRate = _determineCommissionRate(associate, _projectController.text);
        _commissionController.text = _selectedCommissionRate.toStringAsFixed(0); // Show rate
      } else {
        _selectedCommissionRate = 0;
        _commissionController.text = '0';
      }
    });
    _updateTotalAmount();
  }

  void _refreshCommissionFromProject() {
    if (_selectedAssociate == null) return;
    final rate = _determineCommissionRate(_selectedAssociate!, _projectController.text);
    if (rate != _selectedCommissionRate) {
      setState(() {
        _selectedCommissionRate = rate;
        _commissionController.text = rate.toStringAsFixed(0); // Update rate field
      });
      _updateTotalAmount();
    }
  }

  double _determineCommissionRate(Associate associate, String projectName) {
    final normalizedProject = projectName.trim().toLowerCase();
    final project1 = associate.projectName1?.trim().toLowerCase() ?? '';
    final project2 = associate.projectName2?.trim().toLowerCase() ?? '';

    if (project1.isNotEmpty && normalizedProject.contains(project1)) {
      return (associate.commissionProject1 ?? 0).toDouble();
    }
    if (project2.isNotEmpty && normalizedProject.contains(project2)) {
      return (associate.commissionProject2 ?? 0).toDouble();
    }

    // Fallback: use any positive commission even if project doesn't match
    if ((associate.commissionProject1 ?? 0) > 0) return (associate.commissionProject1 ?? 0).toDouble();
    if ((associate.commissionProject2 ?? 0) > 0) return (associate.commissionProject2 ?? 0).toDouble();

    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth = screenSize.width * 0.9;
    final dialogMaxHeight = screenSize.height * 0.85;

    return Dialog(
      child: SizedBox(
        width: dialogWidth,
        height: dialogMaxHeight,
        child: Stack(
          children: [
            SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Plot ${widget.plot.id} - Booking',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      if (_lastErrorMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Last Error: $_lastErrorMessage',
                          style: const TextStyle(color: Colors.red, fontSize: 14),
                        ),
                      ],
                      const SizedBox(height: 12),

                      _buildTextField(
                        controller: _projectController,
                        label: 'Project Name',
                        icon: Icons.apartment,
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                        onChanged: (_) => _refreshCommissionFromProject(),
                      ),
                      _buildTextField(
                        controller: _plotTypeController,
                        label: 'Plot Type',
                        icon: Icons.category,
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      _buildTextField(
                        controller: _clientController,
                        label: 'Client Name',
                        icon: Icons.person,
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      _buildTextField(
                        controller: _customerPhoneController,
                        label: 'Customer Phone',
                        icon: Icons.phone,
                        keyboardType: TextInputType.phone,
                        validator: (v) => v!.length != 10 ? '10 digits required' : null,
                      ),
                      _buildAssociateDropdown(),
                      _buildTextField(
                        controller: _bookedByController,
                        label: 'Associate Name',
                        icon: Icons.person_pin,
                      ),
                      _buildTextField(
                        controller: _dealerPhoneController,
                        label: 'Associate Phone',
                        icon: Icons.phone,
                        keyboardType: TextInputType.phone,
                        validator: (v) => v!.isEmpty || v.length != 10 ? '10 digits required' : null,
                      ),
                      _buildTextField(
                        controller: _commissionController,
                        label: 'Associate Commission Rate (₹)',
                        icon: Icons.attach_money,
                        readOnly: true,
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _areaController,
                              label: 'Plot Area',
                              icon: Icons.square_foot,
                              readOnly: true,
                              validator: (v) => (double.tryParse(v!) ?? 0) <= 0 ? 'Invalid' : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          DropdownButton<AreaUnit>(
                            value: _areaUnit,
                            items: AreaUnit.values
                                .map((u) => DropdownMenuItem(
                              value: u,
                              child: Text(u == AreaUnit.sqYds ? 'Sq.Yds' : 'sq ft'),
                            ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() {
                                  _areaUnit = v;
                                  _updateRemainingArea();
                                  _updateTotalAmount();
                                });
                              }
                            },
                          ),
                        ],
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _bookedAreaController,
                              label: 'Booked Area',
                              icon: Icons.crop_square,
                              keyboardType: TextInputType.number,
                              onChanged: (_) {
                                _updateRemainingArea();
                                _updateTotalAmount();
                              },
                              validator: (v) {
                                final booked = double.tryParse(v!) ?? 0;
                                final total = double.tryParse(_areaController.text) ?? 0;
                                final factor = _areaUnit == AreaUnit.sqFt ? 1 / 9.0 : 1.0;
                                if (booked > total * factor) return 'Exceeds total';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(_areaUnit == AreaUnit.sqYds ? 'Sq.Yds' : 'sq ft'),
                        ],
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _remainingAreaController,
                              label: 'Remaining Area',
                              icon: Icons.space_bar,
                              readOnly: true,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(_areaUnit == AreaUnit.sqYds ? 'Sq.Yds' : 'sq ft'),
                        ],
                      ),

                      _buildTextField(
                        controller: _purchasePriceController,
                        label: 'Purchase Price ',
                        icon: Icons.currency_rupee,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => _updateTotalAmount(),
                        validator: (v) => (double.tryParse(v!) ?? 0) <= 0 ? 'Required' : null,
                      ),

                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Total Amount: ₹${_totalAmount.toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Associate Commission Amount: ₹${_calculatedCommissionAmount.toStringAsFixed(0)}',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                        ),
                      ),

                      _buildTextField(
                        controller: _receivingController,
                        label: 'Receiving Amount (₹)',
                        icon: Icons.payment,
                        keyboardType: TextInputType.number,
                        onChanged: (v) {
                          final rec = double.tryParse(v) ?? 0;
                          setState(() {
                            _pendingController.text = (_totalAmount - rec).toStringAsFixed(0);
                          });
                        },
                        validator: (v) {
                          final rec = double.tryParse(v ?? '') ?? 0;
                          if (rec > _totalAmount) return 'Cannot exceed total';
                          return null;
                        },
                      ),

                      _buildTextField(
                        controller: _pendingController,
                        label: 'Pending Amount (₹)',
                        icon: Icons.money_off,
                        readOnly: true,
                      ),

                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DropdownButtonFormField<String>(
                          value: _selectedPaidThrough,
                          decoration: const InputDecoration(
                            labelText: 'Paid Through',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.payment),
                          ),
                          items: _paidThroughOptions
                              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                          onChanged: (v) => setState(() => _selectedPaidThrough = v!),
                          validator: (v) => v == null ? 'Required' : null,
                        ),
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _bookingDateController,
                              label: 'Booking Date',
                              icon: Icons.calendar_today,
                              readOnly: true,
                              validator: (v) => DateTime.tryParse(v ?? '') == null ? 'Invalid date' : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _selectDate,
                            icon: const Icon(Icons.date_range),
                            label: const Text('Pick'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                            ),
                          ),
                        ],
                      ),

                      Row(
                        children: [
                          const Text('Status:'),
                          Checkbox(
                            value: _status,
                            onChanged: (v) => setState(() => _status = v ?? false),
                          ),
                          const Text('Active'),
                        ],
                      ),

                      const SizedBox(height: 16),
                      const Text('Upload Photo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _pickImage(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library),
                              label: const Text('Gallery'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _pickImage(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt),
                              label: const Text('Camera'),
                            ),
                          ),
                        ],
                      ),
                      if (_uploadedPhoto != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(_uploadedPhoto!, height: 150, width: double.infinity, fit: BoxFit.cover),
                          ),
                        ),

                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : () async {
                            if (_formKey.currentState!.validate()) {
                              final localPlot = PlotInfo.clone(widget.plot);

                              final purchasePrice = double.tryParse(_purchasePriceController.text) ?? 0;
                              final bookedArea = double.tryParse(_bookedAreaController.text) ?? 0;
                              final totalAmountValue = purchasePrice * (bookedArea / (_areaUnit == AreaUnit.sqFt ? 9.0 : 1.0));

                              localPlot.clientName = _clientController.text;
                              localPlot.fare = purchasePrice;
                              localPlot.totalAmount = totalAmountValue;
                              localPlot.receivingAmount = double.tryParse(_receivingController.text) ?? 0;
                              localPlot.bookedArea = bookedArea;
                              localPlot.area = '${_areaController.text} ${_areaUnit == AreaUnit.sqYds ? 'Sq.Yds' : 'sq ft'}';
                              localPlot.areaUnit = _areaUnit;
                              localPlot.photoPath = _uploadedPhoto?.path;
                              localPlot.projectName = _projectController.text;
                              localPlot.pendingAmount = totalAmountValue - localPlot.receivingAmount;
                              localPlot.paidThrough = _selectedPaidThrough;
                              localPlot.bookedByDealer = _bookedByController.text;
                              localPlot.customerPhone = _customerPhoneController.text;
                              localPlot.dealerPhone = _dealerPhoneController.text;
                              localPlot.bookingDate = DateTime.parse(_bookingDateController.text);
                              localPlot.plotType = _plotTypeController.text;
                              localPlot.status = _status;
                              localPlot.bookingStatus = BookingStatus.pending;

                              localPlot.updateCalculations(
                                newFare: purchasePrice,
                                newBookedArea: bookedArea,
                                newUnit: _areaUnit,
                              );

                              try {
                                await _submitBookingAPI(localPlot);
                                widget.onSave(localPlot);
                              } catch (e) {
                                // Error already shown
                              }
                            }
                          },
                          child: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text('Submit Booking', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black54,
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}