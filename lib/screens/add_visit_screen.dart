import 'package:flutter/material.dart';
import '../model/totalBookingList_Model.dart';
import '../service/total_booking_service.dart';
import '../service/auth_manager.dart';
import '/service/associate_notification_service.dart'; // ✅ Notifications
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';

class TotalBookingListScreen extends StatefulWidget {
  const TotalBookingListScreen({super.key});

  @override
  State<TotalBookingListScreen> createState() => _TotalBookingListScreenState();
}

class _TotalBookingListScreenState extends State<TotalBookingListScreen> {
  TotalBookingListModel? bookingData;
  bool loading = true;
  String? phoneNumber; // To store dynamic phone

  @override
  void initState() {
    super.initState();
    _loadPhoneAndFetchBookings();
  }

  /// Fetch phone from session and then load bookings
  Future<void> _loadPhoneAndFetchBookings() async {
    final session = await AuthManager.getCurrentSession();
    phoneNumber = session?.userMobile ?? session?.phone;

    if (phoneNumber == null || phoneNumber!.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Unable to fetch user phone number")),
        );
        setState(() {
          loading = false;
        });
      }
      return;
    }

    await fetchBookings();
  }

  Future<void> fetchBookings() async {
    if (phoneNumber == null) return;

    try {
      final data = await TotalBookingService.getBookingHistory(phoneNumber!);
      if (mounted) {
        setState(() {
          bookingData = data;
          loading = false;
        });

        // ✅ Add notification safely when bookings are loaded
        if (data?.history.isNotEmpty ?? false) {
          await AssociateNotificationService.addCommissionNotification(
            description:
            "Viewed commission & booking list (${data!.history.length} records)",
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error loading bookings: $e")),
        );
      }
    }
  }

  // ------------------------------------
  // PDF Export for Single Booking
  // ------------------------------------
  Future<void> generateSinglePdf(BookingCommissionHistory b) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) => pw.Column(children: [
          pw.Text("Booking Details",
              style: pw.TextStyle(
                  fontSize: 26,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.deepPurple)),
          pw.SizedBox(height: 20),
          pw.Table.fromTextArray(
            headers: ["Field", "Value"],
            data: [
              ["Project", b.projectName ?? "N/A"],
              ["Plot No", b.plotNumber ?? "N/A"],
              ["Booking Date", b.bookingDate ?? "N/A"],
              ["Area", b.bookingArea ?? "N/A"],
              ["Purchase Price", b.purchasePrice ?? "N/A"],
              ["Commission", "₹${b.commission ?? 0}"],
            ],
          )
        ]),
      ),
    );

    await saveAndOpen(pdf, "${b.plotNumber}_Booking.pdf");
  }

  // ------------------------------------
  // PDF Export for All Bookings
  // ------------------------------------
  Future<void> generateAllPdf() async {
    if (bookingData?.history.isEmpty ?? true) return;

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context context) => [
          pw.Text("All Booking Report",
              style: pw.TextStyle(
                  fontSize: 28,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.deepPurple)),
          pw.SizedBox(height: 20),
          pw.Table.fromTextArray(
            headers: ["Project", "Plot", "Area", "Price", "Commission"],
            data: bookingData!.history.map((b) {
              return [
                b.projectName ?? "N/A",
                b.plotNumber ?? "N/A",
                b.bookingArea ?? "N/A",
                b.purchasePrice ?? "N/A",
                "₹${b.commission ?? 0}"
              ];
            }).toList(),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.deepPurple),
            headerStyle: pw.TextStyle(
                color: PdfColors.white, fontWeight: pw.FontWeight.bold),
          )
        ],
      ),
    );

    await saveAndOpen(pdf, "All_Bookings.pdf");
  }

  // ------------------------------------
  Future<void> saveAndOpen(pw.Document pdf, String name) async {
    final dir = await getTemporaryDirectory();
    final file = File("${dir.path}/$name");
    await file.writeAsBytes(await pdf.save());

    // Open PDF
    await OpenFile.open(file.path);

    // Share PDF
    await Share.shareXFiles([XFile(file.path)], text: "Booking Report PDF");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Get Commission",
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
            onPressed:
            (bookingData?.history.isEmpty ?? true) ? null : generateAllPdf,
            tooltip: "Export All to PDF",
          )
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : phoneNumber == null
          ? const Center(child: Text("User not logged in properly"))
          : (bookingData?.history.isEmpty ?? true)
          ? const Center(child: Text("No bookings found"))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: bookingData?.history.length ?? 0,
        itemBuilder: (context, index) {
          final b = bookingData!.history[index];
          return buildBookingCard(b);
        },
      ),
    );
  }

  Widget buildBookingCard(BookingCommissionHistory b) {
    return GestureDetector(
      onTap: () => generateSinglePdf(b),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.list_alt, size: 40, color: Colors.deepPurple),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.projectName ?? "Unknown Project",
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    Text("Plot: ${b.plotNumber ?? "N/A"}",
                        style: const TextStyle(color: Colors.grey)),
                    Text("Commission: ₹${b.commission ?? 0}",
                        style: const TextStyle(
                            color: Colors.green,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                  ]),
            ),
            Text(b.bookingDate ?? "N/A",
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
