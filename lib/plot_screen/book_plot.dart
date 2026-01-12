import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/plot_screen/hh.dart';
import '/plot_screen/new_screen.dart';
import '/DirectLogin/DirectLoginPage.dart';
import '/DirectLogin/client_visit.dart';
import '/provider/user_provider.dart';
import '/Add_associate/add_associate_screen.dart';
import '/plot_screen/third_plot.dart';

class BookPlotScreen extends StatefulWidget {
  const BookPlotScreen({Key? key}) : super(key: key);

  @override
  State<BookPlotScreen> createState() => _BookPlotScreenState();
}

class _BookPlotScreenState extends State<BookPlotScreen> {
  int _currentIndex = 1;

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Book Plot',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFFFFD700),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _plotButton(
              text: "Defence Enclave Phase 2",
              color: Colors.blue,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PlotLayoutScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            _plotButton(
              text: "Prime City Project",
              color: Colors.green,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PlotScreen(),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            _plotButton(
              text: "Green Valley Project",
              color: Colors.orange,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PlotScreent (),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(userProvider),
    );
  }

  Widget _plotButton({
    required String text,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 220,
      height: 60,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar(UserProvider userProvider) {
    return BottomNavigationBar(
      backgroundColor: const Color(0xFFFFD700),
      currentIndex: _currentIndex,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Colors.black,
      unselectedItemColor: Colors.grey,
      showUnselectedLabels: true,
      onTap: (index) {
        setState(() => _currentIndex = index);

        if (index == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DirectloginPage()),
          );
        } else if (index == 2) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const ClientVisitScreen()),
          );
        } else if (index == 3) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AddAssociateScreen()),
          );
        }
      },
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
        BottomNavigationBarItem(icon: Icon(Icons.bookmark), label: "Bookings"),
        BottomNavigationBarItem(icon: Icon(Icons.visibility), label: "Client Visit"),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: "Add Associate"),
      ],
    );
  }
}
