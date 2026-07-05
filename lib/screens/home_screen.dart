import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../models/user_model.dart';
import '../models/medication.dart';
import 'auth_screen.dart';
import 'add_medication_screen.dart';
import 'compliance_screen.dart';
import 'appointments_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _auth = AuthService();
  final DatabaseService _dbService = DatabaseService();
  final NotificationService _notificationService = NotificationService();
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<UserModel?>(context);
    final userName = user?.name ?? 'Guest';

    if (_selectedIndex == 2) {
      return const AppointmentsScreen();
    }
    if (_selectedIndex == 3) {
      return const ComplianceScreen();
    }

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('My Medications'),
        backgroundColor: Colors.blue[900],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, size: 32),
            onPressed: () async {
              await _auth.signOut();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const AuthScreen()),
                );
              }
            },
          )
        ],
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<Medication>>(
              stream: _dbService.getMedications(user.uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Error loading medications'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final meds = snapshot.data ?? [];

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Hello, $userName!',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[900],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Today\'s Schedule',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (meds.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24.0),
                          child: Text(
                            'No medications scheduled. Tap + to add.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 22, color: Colors.grey),
                          ),
                        )
                      else
                        ...meds.map((med) => _buildMedicationCard(med, user.uid)).toList(),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddMedicationScreen()),
          );
        },
        backgroundColor: Colors.blue[800],
        icon: const Icon(Icons.add, size: 32, color: Colors.white),
        label: const Text('Add Med', style: TextStyle(fontSize: 20, color: Colors.white)),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: Colors.blue[900],
        unselectedItemColor: Colors.grey[600],
        selectedFontSize: 18,
        unselectedFontSize: 16,
        iconSize: 36,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.medication), label: 'Meds'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Appts'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Stats'),
        ],
      ),
    );
  }

  Widget _buildMedicationCard(Medication med, String uid) {
    bool isLowStock = med.remainingPills <= 5;

    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isLowStock)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.orange[800],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28),
                  const SizedBox(width: 8),
                  Text(
                    'LOW STOCK: Only ${med.remainingPills} left!',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        med.name,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text(
                      med.specificTimes.isNotEmpty ? med.specificTimes.first : '8:00 AM',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue[900]),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Dosage: ${med.dosage}',
                  style: const TextStyle(fontSize: 22, color: Colors.black87),
                ),
                const SizedBox(height: 24),
                // Action Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _actionButton('Skip', Icons.close, Colors.red[100]!, Colors.red[800]!, () async {
                      await _dbService.logMedicationAction(uid, med.id ?? '', 'Skipped');
                      _showSnackBar('Marked as Skipped');
                    }),
                    _actionButton('Snooze', Icons.snooze, Colors.orange[100]!, Colors.orange[800]!, () async {
                      await _dbService.logMedicationAction(uid, med.id ?? '', 'Snoozed');
                      // In a full implementation, we'd schedule a one-off alarm for 10 mins here
                      _showSnackBar('Snoozed for 10 minutes');
                    }),
                    _actionButton('Taken', Icons.check, Colors.green[100]!, Colors.green[800]!, () async {
                      await _dbService.logMedicationAction(uid, med.id ?? '', 'Taken');
                      if (med.remainingPills > 0) {
                        final updatedMed = Medication(
                          id: med.id,
                          name: med.name,
                          dosage: med.dosage,
                          frequency: med.frequency,
                          specificTimes: med.specificTimes,
                          duration: med.duration,
                          remainingPills: med.remainingPills - 1,
                          totalPills: med.totalPills,
                        );
                        await _dbService.updateMedication(uid, updatedMed);
                      }
                      _showSnackBar('Marked as Taken');
                    }),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 18)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _actionButton(String label, IconData icon, Color bgColor, Color fgColor, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 36, color: fgColor),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: fgColor),
            ),
          ],
        ),
      ),
    );
  }
}
