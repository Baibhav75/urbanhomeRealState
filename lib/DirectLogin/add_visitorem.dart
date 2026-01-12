import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '/Model/add_visitor.dart';
import '/service/add_visitor_service.dart';
import 'package:intl/intl.dart';

// Import your HomeScreen (Dashboard)
import '/HomeScreen.dart'; // <-- Ye path apne according change kar dena

class AddVisitorScreenem extends StatefulWidget {
  const AddVisitorScreenem({super.key});

  @override
  State<AddVisitorScreenem> createState() => _AddVisitorScreenState();
}

class _AddVisitorScreenState extends State<AddVisitorScreenem> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _purposeController = TextEditingController();

  final VisitorService _service = VisitorService();
  bool _isLoading = false;

  // Current date & time (auto refresh every second for live feel)
  String get _currentDateTime =>
      DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true); // ← UI ko batao loading shuru

    FocusScope.of(context).unfocus(); // ← Keyboard hide

    final visitor = Visitor(
      name: _nameController.text.trim(),
      mobileNo: _mobileController.text.trim(),
      purpose: _purposeController.text.trim(),
      date: DateTime.now(),
    ); // ← Perfect object creation
    final success = await _service.addVisitor(visitor);

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (success) {
      // Success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Visitor added successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Clear form
      _nameController.clear();
      _mobileController.clear();
      _purposeController.clear();

      // Direct Dashboard (HomeScreen) pe le jao - poora stack clear karke
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
            (route) => false, // Sab routes hata do, sirf HomeScreen bache
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to add visitor. Try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Visitor'),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Visitor Details',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // Name Field
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Name *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.person_outline),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) return 'Please enter name';
                    if (trimmed.length < 3) return 'Name too short';
                    if (!RegExp(r'^[A-Za-z ]+$').hasMatch(trimmed)) {
                      return 'Only letters and spaces allowed';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Mobile Field (Optional)
                TextFormField(
                  controller: _mobileController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Mobile No (Optional)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.phone_android),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  validator: (value) {
                    final digits = value?.trim() ?? '';
                    if (digits.isEmpty) return null;
                    if (digits.length != 10) return 'Enter 10-digit mobile number';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Purpose Field
                TextFormField(
                  controller: _purposeController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Purpose of Visit *',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.note_alt_outlined),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty) return 'Please enter purpose';
                    if (text.length < 4) return 'Purpose too short';
                    return null;
                  },
                ),
                const SizedBox(height: 28),

                // Live Time Display
                Card(
                  elevation: 2,
                  color: Colors.deepPurple.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.access_time_filled, color: Colors.deepPurple.shade600),
                        const SizedBox(width: 12),
                        Text(
                          'Entry Time: $_currentDateTime',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.deepPurple.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                // Submit Button with Loading
                ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'Add Visitor',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}