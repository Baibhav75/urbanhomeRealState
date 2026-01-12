import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '/Model/AttendanceRecord.dart';
import '/Model/attendance_summary.dart';
import '/service/attendancerecordService.dart';

class AttendanceScreent extends StatefulWidget {
  const AttendanceScreent({Key? key}) : super(key: key);

  @override
  State<AttendanceScreent> createState() => _AttendanceScreentState();
}

class _AttendanceScreentState extends State<AttendanceScreent> with SingleTickerProviderStateMixin {
  final AttendanceService _attendanceService = AttendanceService();
  late TabController _tabController;

  // Tab data
  List<PendingAttendance> _pendingAttendance = [];
  List<AttendanceRecord> _allAttendance = [];
  List<AbsentStaff> _absentStaff = [];

  bool _isLoading = false;
  String _errorMessage = '';
  int _currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          _currentTabIndex = _tabController.index;
        });
        _loadDataForTab(_tabController.index);
      }
    });
    _loadDataForTab(0); // Load Today tab by default
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDataForTab(int tabIndex) async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      switch (tabIndex) {
        case 0: // Today - Pending attendance
          await _fetchPendingAttendance();
          break;
        case 1: // Weeks
          await _fetchAttendanceForWeeks();
          break;
        case 2: // Months
          await _fetchAttendanceForMonths();
          break;
        case 3: // All - Absent staff
          await _fetchAbsentStaff();
          break;
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Fetch pending attendance from API
  Future<void> _fetchPendingAttendance() async {
    try {
      final response = await http.get(
        Uri.parse('https://neourbanhomes.in/api/attendance/pending'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['data'] != null) {
          setState(() {
            _pendingAttendance = (data['data'] as List)
                .map((item) => PendingAttendance.fromJson(item))
                .toList();
          });
        }
      } else {
        throw Exception('Failed to load pending attendance');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: $e';
      });
    }
  }

  // Fetch attendance for weeks (last 7 days)
  Future<void> _fetchAttendanceForWeeks() async {
    try {
      final response = await _attendanceService.getAttendanceRecords();
      final now = DateTime.now();
      final weekAgo = now.subtract(const Duration(days: 7));

      setState(() {
        _allAttendance = response.data.where((record) {
          return record.createDate.isAfter(weekAgo);
        }).toList();
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: $e';
      });
    }
  }

  // Fetch attendance for months (last 30 days)
  Future<void> _fetchAttendanceForMonths() async {
    try {
      final response = await _attendanceService.getAttendanceRecords();
      final now = DateTime.now();
      final monthAgo = now.subtract(const Duration(days: 30));

      setState(() {
        _allAttendance = response.data.where((record) {
          return record.createDate.isAfter(monthAgo);
        }).toList();
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: $e';
      });
    }
  }

  // Fetch absent staff from API
  Future<void> _fetchAbsentStaff() async {
    try {
      final response = await http.get(
        Uri.parse('https://neourbanhomes.in/Api/AbsentStaffAttendenceRecord'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['absentStaff'] != null) {
          setState(() {
            _absentStaff = (data['absentStaff'] as List)
                .map((item) => AbsentStaff.fromJson(item))
                .toList();
          });
        }
      } else {
        throw Exception('Failed to load absent staff');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: $e';
      });
    }
  }

  Future<void> _approveRecord(String id) async {
    final result = await _attendanceService.acceptAttendance(id);
    if (mounted) {
      final message = result.toLowerCase().contains('failed')
          ? result
          : 'Attendance successfully accepted';
      Navigator.of(context).maybePop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );
    }
    _removePendingRecord(id);
  }

  Future<void> _rejectRecord(String id) async {
    final result = await _attendanceService.rejectAttendance(id);
    if (mounted) {
      final message = result.toLowerCase().contains('failed')
          ? result
          : 'Attendance successfully rejected';
      Navigator.of(context).maybePop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
    _removePendingRecord(id);
  }

  void _removePendingRecord(String id) {
    setState(() {
      _pendingAttendance.removeWhere((record) => record.id.toString() == id);
    });
  }

  String _resolveImageUrl(String url) {
    if (url.isEmpty) return url;
    final trimmed = url.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return 'https://neourbanhomes.in$normalized';
  }

  void _showImagePreview(String url, String title) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(title),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Expanded(
              child: InteractiveViewer(
                child: Image.network(
                  _resolveImageUrl(url),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: double.infinity,
                      height: 250,
                      color: Colors.grey.shade300,
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.broken_image, size: 48, color: Colors.red),
                          SizedBox(height: 8),
                          Text('Failed to load image'),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
        'Attendance Records',
        style: TextStyle(color: Colors.black),
    ),
    backgroundColor: const Color(0xFFFFD700),
    iconTheme: const IconThemeData(color: Colors.black), // Yeh line add ki → back arrow + all icons black
    bottom: TabBar(
    controller: _tabController,
    indicatorColor: Colors.black,
    labelColor: Colors.black,
    unselectedLabelColor: Colors.black.withOpacity(0.6), // optional: thoda better contrast
    tabs: const [
    Tab(text: 'Today'),
    Tab(text: 'Weeks'),
    Tab(text: 'Months'),
    Tab(text: 'All'),
    ],
    ),
    actions: [
    IconButton(
    icon: const Icon(Icons.refresh, color: Colors.black), // Refresh icon explicitly black
    onPressed: _isLoading ? null : () => _loadDataForTab(_currentTabIndex),
    tooltip: 'Refresh',
    ),
    ],
    ),
      body: RefreshIndicator(
        onRefresh: () => _loadDataForTab(_currentTabIndex),
        color: Colors.blueAccent,
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildTodayTab(),
            _buildWeeksTab(),
            _buildMonthsTab(),
            _buildAllTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(_errorMessage, style: const TextStyle(color: Colors.red)),
          ],
        ),
      );
    }

    if (_pendingAttendance.isEmpty) {
      return const Center(child: Text('No pending attendance records'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingAttendance.length,
      itemBuilder: (context, index) {
        final record = _pendingAttendance[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade100,
              foregroundColor: Colors.blue.shade800,
              child: Text(
                record.employeeName.isNotEmpty ? record.employeeName[0].toUpperCase() : '?',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            title: Text(
              record.employeeName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${record.employeeType} • ${DateFormat('hh:mm a').format(record.checkInTime)}',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showAttendanceDetail(record),
          ),
        );
      },
    );
  }

  void _showAttendanceDetail(PendingAttendance record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.6,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                _buildPendingAttendanceCard(record),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPendingAttendanceCard(PendingAttendance record) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xfffdfbfb), Color(0xffebedee)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.blue.shade100,
                foregroundColor: Colors.blue.shade800,
                child: Text(
                  record.employeeName.isNotEmpty
                      ? record.employeeName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.employeeName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      record.employeeType,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.pending, size: 16, color: Colors.orange),
                    const SizedBox(width: 4),
                    Text(
                      record.status,
                      style: const TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _infoTile(
                  icon: Icons.calendar_today,
                  label: 'Created',
                  value: DateFormat('dd MMM, hh:mm a').format(record.createDate),
                ),
                const Divider(height: 18),
                _infoTile(
                  icon: Icons.login,
                  label: 'Check-in',
                  value: DateFormat('dd MMM, hh:mm a').format(record.checkInTime),
                  helper: record.checkInLocation,
                ),
                if (record.checkOutTime != null) ...[
                  const SizedBox(height: 8),
                  _infoTile(
                    icon: Icons.logout,
                    label: 'Check-out',
                    value: DateFormat('dd MMM, hh:mm a').format(record.checkOutTime!),
                    helper: record.checkOutLocation,
                  ),
                ],
                if (record.hoursWorked.isNotEmpty) ...[
                  const Divider(height: 18),
                  _infoTile(
                    icon: Icons.access_time,
                    label: 'Hours Worked',
                    value: record.hoursWorked,
                  ),
                ],
                if (record.empMob.isNotEmpty) ...[
                  const Divider(height: 18),
                  _infoTile(
                    icon: Icons.phone,
                    label: 'Phone',
                    value: record.empMob,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Image icons row
          Row(
            children: [
              if (record.checkInImage.isNotEmpty)
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showImagePreview(record.checkInImage, 'Check-in Image'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt, color: Colors.green.shade700),
                          const SizedBox(width: 8),
                          const Text('Check-in', style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
              if (record.checkInImage.isNotEmpty && record.checkOutImage.isNotEmpty)
                const SizedBox(width: 8),
              if (record.checkOutImage.isNotEmpty)
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showImagePreview(record.checkOutImage, 'Check-out Image'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt, color: Colors.blue.shade700),
                          const SizedBox(width: 8),
                          const Text('Check-out', style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          // Accept/Reject buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _approveRecord(record.id.toString()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.check),
                  label: const Text('Accept'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _rejectRecord(record.id.toString()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.close),
                  label: const Text('Reject'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeksTab() {
    return _buildAttendanceListTab();
  }

  Widget _buildMonthsTab() {
    return _buildAttendanceListTab();
  }

  Map<String, List<AttendanceRecord>> _groupAttendanceByEmployee(List<AttendanceRecord> records) {
    final Map<String, List<AttendanceRecord>> grouped = {};
    for (final record in records) {
      final key = record.employeeName.isNotEmpty ? record.employeeName : 'Unknown';
      grouped.putIfAbsent(key, () => []);
      grouped[key]!.add(record);
    }
    return grouped;
  }

  // NEW FUNCTION: Calculate Present/Absent for Weeks & Months
  Map<String, dynamic> _calculateAttendanceSummary(
      List<AttendanceRecord> allRecords,
      String employeeName,
      int totalDays,
      ) {
    final employeeRecords = allRecords
        .where((r) => r.employeeName == employeeName)
        .toList();

    final Set<String> presentDates = employeeRecords
        .map((r) => DateFormat('yyyy-MM-dd').format(r.createDate))
        .toSet();

    final int presentCount = presentDates.length;
    final int absentCount = totalDays - presentCount;

    return {
      'present': presentCount,
      'absent': absentCount > 0 ? absentCount : 0,
      'total': totalDays,
    };
  }

  // UPDATED: Now shows Present/Absent count on Weeks & Months tab
  Widget _buildAttendanceListTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(_errorMessage, style: const TextStyle(color: Colors.red)),
          ],
        ),
      );
    }

    if (_allAttendance.isEmpty) {
      return const Center(child: Text('No attendance records found'));
    }

    final grouped = _groupAttendanceByEmployee(_allAttendance);
    final employeeNames = grouped.keys.toList()..sort();

    // Total days: 7 for Weeks, 30 for Months
    final int totalDays = _currentTabIndex == 1 ? 7 : 30;

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: employeeNames.length,
      itemBuilder: (context, index) {
        final name = employeeNames[index];
        final records = grouped[name]!;
        final latestRecord = records.first;

        // Calculate Present/Absent
        final summary = _calculateAttendanceSummary(_allAttendance, name, totalDays);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade100,
              foregroundColor: Colors.blue.shade800,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Present / Absent Badges
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Present: ${summary['present']}',
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Absent: ${summary['absent']}',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${latestRecord.employeeType} • ${DateFormat('dd MMM').format(latestRecord.createDate)}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showAttendanceRecordsForEmployee(name, records),
          ),
        );
      },
    );
  }

  void _showAttendanceRecordsForEmployee(String name, List<AttendanceRecord> records) {
    records.sort((a, b) => b.createDate.compareTo(a.createDate));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.6,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 50,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                Text(
                  name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ...records.map((record) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildAttendanceCard(record),
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceCard(AttendanceRecord record) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xfffdfbfb), Color(0xffebedee)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.blue.shade100,
                foregroundColor: Colors.blue.shade800,
                child: Text(
                  record.employeeName.isNotEmpty
                      ? record.employeeName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.employeeName,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      record.employeeType,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _infoTile(
                  icon: Icons.calendar_today,
                  label: 'Created',
                  value: DateFormat('dd MMM, hh:mm a').format(record.createDate),
                ),
                const Divider(height: 18),
                _infoTile(
                  icon: Icons.login,
                  label: 'Check-in',
                  value: DateFormat('dd MMM, hh:mm a').format(record.checkInTime),
                  helper: record.checkInLocation,
                ),
                if (record.checkOutTime != null) ...[
                  const SizedBox(height: 8),
                  _infoTile(
                    icon: Icons.logout,
                    label: 'Check-out',
                    value: DateFormat('dd MMM, hh:mm a').format(record.checkOutTime!),
                    helper: record.checkOutLocation,
                  ),
                ],
                if (record.hoursWorked != null && record.hoursWorked!.isNotEmpty) ...[
                  const Divider(height: 18),
                  _infoTile(
                    icon: Icons.access_time,
                    label: 'Hours Worked',
                    value: record.hoursWorked!,
                  ),
                ],
                if (record.empMob.isNotEmpty) ...[
                  const Divider(height: 18),
                  _infoTile(
                    icon: Icons.phone,
                    label: 'Phone',
                    value: record.empMob,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (record.checkInImage.isNotEmpty)
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showImagePreview(record.checkInImage, 'Check-in Image'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt, color: Colors.green.shade700),
                          const SizedBox(width: 8),
                          const Text('Check-in', style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
              if (record.checkInImage.isNotEmpty && record.checkOutImage != null && record.checkOutImage!.isNotEmpty)
                const SizedBox(width: 8),
              if (record.checkOutImage != null && record.checkOutImage!.isNotEmpty)
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showImagePreview(record.checkOutImage!, 'Check-out Image'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt, color: Colors.blue.shade700),
                          const SizedBox(width: 8),
                          const Text('Check-out', style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAllTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text(_errorMessage, style: const TextStyle(color: Colors.red)),
          ],
        ),
      );
    }

    if (_absentStaff.isEmpty) {
      return const Center(child: Text('No absent staff records'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _absentStaff.length,
      itemBuilder: (context, index) {
        final staff = _absentStaff[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            leading: CircleAvatar(
              backgroundColor: Colors.red.shade100,
              foregroundColor: Colors.red.shade800,
              child: Text(
                staff.fullname.isNotEmpty ? staff.fullname[0].toUpperCase() : '?',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            title: Text(staff.fullname, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              staff.position,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showAbsentStaffDetail(staff),
          ),
        );
      },
    );
  }

  void _showAbsentStaffDetail(AbsentStaff staff) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                _buildAbsentStaffCard(staff),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAbsentStaffCard(AbsentStaff staff) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xffffebee), Color(0xfffce4ec)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.red.shade100,
                foregroundColor: Colors.red.shade800,
                child: Text(
                  staff.fullname.isNotEmpty
                      ? staff.fullname[0].toUpperCase()
                      : '?',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      staff.fullname,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      staff.position,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.warning, size: 16, color: Colors.red),
                    const SizedBox(width: 4),
                    Text(
                      staff.status,
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                _infoTile(
                  icon: Icons.badge,
                  label: 'Staff ID',
                  value: staff.staffId,
                ),
                const Divider(height: 18),
                _infoTile(
                  icon: Icons.phone,
                  label: 'Phone',
                  value: staff.phone,
                ),
                const Divider(height: 18),
                _infoTile(
                  icon: Icons.calendar_today,
                  label: 'Date',
                  value: staff.date != null
                      ? DateFormat('dd MMM, yyyy').format(staff.date!)
                      : 'N/A',
                ),
                const Divider(height: 18),
                _infoTile(
                  icon: Icons.info,
                  label: 'Action',
                  value: staff.action,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String label,
    required String value,
    String? helper,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.blueGrey.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.blueGrey),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (helper != null && helper.isNotEmpty)
                Text(
                  helper,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// Model classes (unchanged)
class PendingAttendance {
  final int id;
  final String employeeName;
  final String empId;
  final String empMob;
  final String employeeType;
  final DateTime createDate;
  final DateTime checkInTime;
  final DateTime? checkOutTime;
  final String checkInLocation;
  final String checkOutLocation;
  final String checkInImage;
  final String checkOutImage;
  final String hoursWorked;
  final String status;
  final String action;
  final String? adminAction;

  PendingAttendance({
    required this.id,
    required this.employeeName,
    required this.empId,
    required this.empMob,
    required this.employeeType,
    required this.createDate,
    required this.checkInTime,
    this.checkOutTime,
    required this.checkInLocation,
    required this.checkOutLocation,
    required this.checkInImage,
    required this.checkOutImage,
    required this.hoursWorked,
    required this.status,
    required this.action,
    this.adminAction,
  });

  factory PendingAttendance.fromJson(Map<String, dynamic> json) {
    return PendingAttendance(
      id: json['Id'] ?? 0,
      employeeName: json['EmployeeName'] ?? '',
      empId: json['EmpId'] ?? '',
      empMob: json['EmpMob'] ?? '',
      employeeType: json['EmployeeType'] ?? '',
      createDate: DateTime.parse(json['Createdate'] ?? DateTime.now().toIso8601String()),
      checkInTime: DateTime.parse(json['CheckInTime'] ?? DateTime.now().toIso8601String()),
      checkOutTime: json['CheckOutTime'] != null
          ? DateTime.parse(json['CheckOutTime'])
          : null,
      checkInLocation: json['CheckInLocation'] ?? '',
      checkOutLocation: json['CheckOutLocation'] ?? '',
      checkInImage: json['CheckInImage'] ?? '',
      checkOutImage: json['CheckOutImage'] ?? '',
      hoursWorked: json['HoursWorked'] ?? '',
      status: json['Status'] ?? '',
      action: json['Action'] ?? '',
      adminAction: json['AdminAction'],
    );
  }
}

class AbsentStaff {
  final String staffId;
  final String fullname;
  final String phone;
  final String position;
  final DateTime? date;
  final String status;
  final String action;

  AbsentStaff({
    required this.staffId,
    required this.fullname,
    required this.phone,
    required this.position,
    this.date,
    required this.status,
    required this.action,
  });

  factory AbsentStaff.fromJson(Map<String, dynamic> json) {
    return AbsentStaff(
      staffId: json['Staff_Id'] ?? '',
      fullname: json['Fullname'] ?? '',
      phone: json['Phone'] ?? '',
      position: json['Position'] ?? '',
      date: json['date'] != null
          ? DateTime.parse(json['date'])
          : null,
      status: json['Status'] ?? '',
      action: json['Action'] ?? '',
    );
  }
}