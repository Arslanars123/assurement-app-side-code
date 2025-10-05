import 'package:flutter/material.dart';

class EditAddressNoteScreen extends StatefulWidget {
  final Map<String, dynamic> note;

  const EditAddressNoteScreen({super.key, required this.note});

  @override
  State<EditAddressNoteScreen> createState() => _EditAddressNoteScreenState();
}

class _EditAddressNoteScreenState extends State<EditAddressNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _itemController;
  String? _selectedProjectManager;
  String? _selectedProfession;
  String? _selectedBuildingPart;
  String? _selectedDrawing;
  List<String> _selectedWorkers = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _itemController = TextEditingController(text: widget.note['item']);
    _selectedProjectManager = widget.note['projectManager'];
    _selectedProfession = widget.note['profession'];
    _selectedBuildingPart = widget.note['buildingPart'];
    _selectedDrawing = widget.note['drawing'];
    _selectedWorkers = List<String>.from(widget.note['selectedWorkers'] ?? []);
  }

  @override
  void dispose() {
    _itemController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // TODO: Implement form submission
      await Future.delayed(const Duration(seconds: 2)); // Simulate API call
      
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Address note updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update address note: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Address Note'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _itemController,
              decoration: const InputDecoration(
                labelText: 'Item',
                hintText: 'Enter item description',
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter an item';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedProjectManager,
              decoration: const InputDecoration(
                labelText: 'Project Manager',
                hintText: 'Select project manager',
              ),
              items: const [
                DropdownMenuItem(value: 'manager1', child: Text('Manager 1')),
                DropdownMenuItem(value: 'manager2', child: Text('Manager 2')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedProjectManager = value;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedProfession,
              decoration: const InputDecoration(
                labelText: 'Profession',
                hintText: 'Select profession',
              ),
              items: const [
                DropdownMenuItem(value: 'profession1', child: Text('Profession 1')),
                DropdownMenuItem(value: 'profession2', child: Text('Profession 2')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedProfession = value;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedBuildingPart,
              decoration: const InputDecoration(
                labelText: 'Building Part',
                hintText: 'Select building part',
              ),
              items: const [
                DropdownMenuItem(value: 'part1', child: Text('Building Part 1')),
                DropdownMenuItem(value: 'part2', child: Text('Building Part 2')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedBuildingPart = value;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedDrawing,
              decoration: const InputDecoration(
                labelText: 'Drawing',
                hintText: 'Select drawing',
              ),
              items: const [
                DropdownMenuItem(value: 'drawing1', child: Text('Drawing 1')),
                DropdownMenuItem(value: 'drawing2', child: Text('Drawing 2')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedDrawing = value;
                });
              },
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitForm,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Update Address Note'),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 