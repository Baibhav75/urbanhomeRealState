import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/plot_screen/book_plot.dart';
import '/DirectLogin/DirectLoginPage.dart';
import '/Add_associate/add_associate_screen.dart';
import '/provider/user_provider.dart';
import '/Model/follow_up_summary_model.dart';
import '/service/follow_up_service.dart';

class ClientVisitScreen extends StatefulWidget {
  const ClientVisitScreen({Key? key}) : super(key: key);

  @override
  State<ClientVisitScreen> createState() => _ClientVisitScreenState();
}

class _ClientVisitScreenState extends State<ClientVisitScreen> {
  int _currentIndex = 2;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _visitDateController = TextEditingController();
  final _notesController = TextEditingController();

  List<FollowUpSummary> _summaryList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchFollowUpSummary();
  }

  Future<void> _fetchFollowUpSummary() async {
    try {
      final list = await FollowUpService.fetchFollowUpSummaryList();
      setState(() {
        _summaryList = list;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error fetching summary: $e')));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _visitDateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Client visit details submitted')));
      _nameController.clear();
      _contactController.clear();
      _visitDateController.clear();
      _notesController.clear();
    }
  }

  void _showFollowUpDetails(FollowUpSummary summary) {
    // Filter all follow-ups for this client
    final clientFollowUps = _summaryList
        .where((s) => s.clientName == summary.clientName)
        .toList();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${summary.clientName} Details'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: clientFollowUps.length,
            itemBuilder: (context, index) {
              final s = clientFollowUps[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  title: Text('Project: ${s.projectName}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Contact: ${s.contactNo}'),
                      Text('Last Follow-up: ${s.lastFollowUpDate ?? 'N/A'}'),
                      Text('Next Follow-up: ${s.nextFollowUpDate ?? 'N/A'}'),
                      Text('Last Remark: ${s.lastRemark ?? 'N/A'}'),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Client Visit Detail',
          style: TextStyle(
              color: Colors.black, fontWeight: FontWeight.w600, fontSize: 20),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFFFFD700),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              const SizedBox(height: 30),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Follow-up Summary',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87),
                ),
              ),
              const SizedBox(height: 10),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _summaryList.isEmpty
                  ? const Text('No follow-up summary available.')
                  : ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _summaryList.length,
                itemBuilder: (context, index) {
                  final summary = _summaryList[index];

                  // Count how many follow-ups this client has
                  final followUpCount = _summaryList
                      .where((s) =>
                  s.clientName == summary.clientName)
                      .length;

                  return Card(
                    margin:
                    const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          summary.clientName.isNotEmpty
                              ? summary.clientName[0]
                              : '?',
                        ),
                        backgroundColor: Colors.yellow,
                      ),
                      title: Text(summary.clientName),
                      subtitle: Text(
                          'Contact: ${summary.contactNo} • Total follow-up: $followUpCount'),
                      trailing:
                      const Icon(Icons.arrow_forward_ios),
                      onTap: () => _showFollowUpDetails(summary),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBottomNavigationBar() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    return BottomNavigationBar(
      backgroundColor: const Color(0xFFFFD700),
      currentIndex: _currentIndex,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Colors.black,
      unselectedItemColor: Colors.grey.shade800,
      showUnselectedLabels: true,
      onTap: (index) {
        setState(() {
          _currentIndex = index;
        });

        if (index == 0) {
          Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (context) => const DirectloginPage()));
        } else if (index == 1) {
          Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (context) => const BookPlotScreen()));
        } else if (index == 2) {
          // Already here
        } else if (index == 3) {
          Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (context) => const AddAssociateScreen()));
        }
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: "Home"),
        BottomNavigationBarItem(icon: Icon(Icons.bookmark_rounded), label: "Bookings"),
        BottomNavigationBarItem(icon: Icon(Icons.visibility_rounded), label: "Client Visit"),
        BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: "Add Associate"),
      ],
    );
  }
}
