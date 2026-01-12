

import 'package:flutter/material.dart';
import '/plot_screen/hh.dart';
import '/plot_screen/new_screen.dart';
import'/asscoiate_plot_scren/book_plot.dart';
import'/plot_screen/third_plot.dart';

class NoNav extends StatelessWidget {
  const NoNav({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Book Plot',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF8441B1),
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Defence Enclave Phase 2
            _plotButton(
              text: 'Defence Enclave Phase 2',
              color: const Color(0xFF871BBF),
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

            // Prime City Project
            _plotButton(
              text: 'Prime City Project',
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

            // ✅ Green Valley Project → SAME SCREEN
            _plotButton(
              text: 'Green Valley Project',
              color: Colors.orange,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PlotScreent (), // ✅ CORRECT
                  ),
                );
              },
            ),
          ],
        ),
      ),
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
}