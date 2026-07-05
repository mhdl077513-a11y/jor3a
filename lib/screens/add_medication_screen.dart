import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:provider/provider.dart';
import '../models/medication.dart';
import '../models/user_model.dart';
import '../services/database_service.dart';

class AddMedicationScreen extends StatefulWidget {
  const AddMedicationScreen({Key? key}) : super(key: key);

  @override
  _AddMedicationScreenState createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _dbService = DatabaseService();
  final ImagePicker _picker = ImagePicker();
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _dosageController = TextEditingController();
  final TextEditingController _frequencyController = TextEditingController(text: '1');
  final TextEditingController _remainingPillsController = TextEditingController(text: '30');
  final TextEditingController _totalPillsController = TextEditingController(text: '30');
  
  String _duration = 'Continuous';
  List<String> _specificTimes = ['08:00'];
  bool _isProcessingImage = false;

  @override
  void dispose() {
    _textRecognizer.close();
    _nameController.dispose();
    _dosageController.dispose();
    _frequencyController.dispose();
    _remainingPillsController.dispose();
    _totalPillsController.dispose();
    super.dispose();
  }

  Future<void> _takePhotoAndExtractText() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (image == null) return;

      setState(() => _isProcessingImage = true);

      final inputImage = InputImage.fromFilePath(image.path);
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);

      _parseRecognizedText(recognizedText.text);

    } catch (e) {
      debugPrint("OCR Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to read text from image. Please try again.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessingImage = false);
      }
    }
  }

  void _parseRecognizedText(String rawText) {
    // Simple heuristic for MVP:
    // Look for common dosage indicators (mg, ml, g, mcg)
    final lines = rawText.split('\n').where((line) => line.trim().isNotEmpty).toList();
    
    if (lines.isEmpty) return;

    String foundName = lines.first; // Guess first line is name
    String foundDosage = '';

    final dosageRegex = RegExp(r'\b\d+(\.\d+)?\s*(mg|ml|mcg|g)\b', caseSensitive: false);

    for (int i = 0; i < lines.length; i++) {
      final match = dosageRegex.firstMatch(lines[i]);
      if (match != null) {
        foundDosage = match.group(0) ?? '';
        // If we found dosage on a line, the name might be this line or the previous line
        if (i > 0 && foundName == lines.first) {
           // Refine name guess to the line immediately preceding the dosage
           foundName = lines[i - 1];
        } else if (i == 0) {
           // If dosage is on the first line, the whole line might be the name + dosage
           foundName = lines[i].replaceAll(foundDosage, '').trim();
        }
        break;
      }
    }

    setState(() {
      if (foundName.isNotEmpty) _nameController.text = foundName;
      if (foundDosage.isNotEmpty) _dosageController.text = foundDosage;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Form auto-filled from image! Please verify the details.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _saveMedication() async {
    if (_formKey.currentState!.validate()) {
      final user = Provider.of<UserModel?>(context, listen: false);
      if (user == null) return;

      final med = Medication(
        name: _nameController.text.trim(),
        dosage: _dosageController.text.trim(),
        frequency: int.tryParse(_frequencyController.text) ?? 1,
        specificTimes: _specificTimes,
        duration: _duration,
        remainingPills: int.tryParse(_remainingPillsController.text) ?? 0,
        totalPills: int.tryParse(_totalPillsController.text) ?? 0,
      );

      await _dbService.addMedication(user.uid, med);
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Medication'),
        backgroundColor: Colors.blue[900],
        foregroundColor: Colors.white,
      ),
      body: _isProcessingImage
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(strokeWidth: 6),
                  SizedBox(height: 24),
                  Text('Reading medicine label...', style: TextStyle(fontSize: 24)),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.camera_alt, size: 36),
                      label: const Text('Take Photo of Medicine'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[800],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _takePhotoAndExtractText,
                    ),
                    const SizedBox(height: 32),
                    const Divider(thickness: 2),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Medication Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) => val == null || val.isEmpty ? 'Please enter a name' : null,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _dosageController,
                      decoration: const InputDecoration(
                        labelText: 'Dosage (e.g. 500mg)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) => val == null || val.isEmpty ? 'Please enter a dosage' : null,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _frequencyController,
                            decoration: const InputDecoration(
                              labelText: 'Times per day',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _duration,
                            decoration: const InputDecoration(
                              labelText: 'Duration',
                              border: OutlineInputBorder(),
                            ),
                            items: ['Continuous', 'Weekly', 'Monthly']
                                .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _duration = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _remainingPillsController,
                            decoration: const InputDecoration(
                              labelText: 'Pills Left',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: TextFormField(
                            controller: _totalPillsController,
                            decoration: const InputDecoration(
                              labelText: 'Total Pills',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 48),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[700],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _saveMedication,
                      child: const Text('Save Medication', style: TextStyle(fontSize: 26)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
