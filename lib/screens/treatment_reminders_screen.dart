import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'localization_provider.dart';

class TreatmentReminder {
  final String name;
  final String dose;
  final String frequency;
  final DateTime addedDate;

  TreatmentReminder({
    required this.name,
    required this.dose,
    required this.frequency,
    required this.addedDate,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'dose': dose,
      'frequency': frequency,
      'addedDate': addedDate.toIso8601String(),
    };
  }

  factory TreatmentReminder.fromJson(Map<String, dynamic> json) {
    return TreatmentReminder(
      name: json['name'],
      dose: json['dose'],
      frequency: json['frequency'],
      addedDate: DateTime.parse(json['addedDate']),
    );
  }
}

class TreatmentRemindersScreen extends StatefulWidget {
  const TreatmentRemindersScreen({super.key});

  @override
  State<TreatmentRemindersScreen> createState() =>
      _TreatmentRemindersScreenState();
}

class _TreatmentRemindersScreenState extends State<TreatmentRemindersScreen> {
  List<TreatmentReminder> treatments = [];

  String t(String key) {
    return Provider.of<LocalizationProvider>(context, listen: true).translate(key);
  }

  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
      errorBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Colors.red, width: 2),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    loadTreatments();
  }

  Future<void> saveTreatments() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> jsonList = treatments.map((t) => jsonEncode(t.toJson())).toList();
    await prefs.setStringList('treatments', jsonList);
  }

  Future<void> loadTreatments() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? jsonList = prefs.getStringList('treatments');
    if (jsonList != null) {
      setState(() {
        treatments = jsonList
            .map((jsonStr) => TreatmentReminder.fromJson(jsonDecode(jsonStr)))
            .toList();
      });
    }
  }

  Future<void> _showAddTreatmentDialog() async {
    final _formKey = GlobalKey<FormState>();
    String name = '';
    String dose = '';
    String frequency = '';

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t('add_treatment')),
        content: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  decoration: _inputDecoration(t('treatment_name')),
                  validator: (val) =>
                  val == null || val.isEmpty ? t('please_enter_name') : null,
                  onChanged: (val) => name = val,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  decoration: _inputDecoration(t('dose')),
                  validator: (val) =>
                  val == null || val.isEmpty ? t('please_enter_dose') : null,
                  onChanged: (val) => dose = val,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  decoration: _inputDecoration(t('frequency')),
                  validator: (val) =>
                  val == null || val.isEmpty ? t('please_enter_frequency') : null,
                  onChanged: (val) => frequency = val,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t('cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_formKey.currentState!.validate()) {
                setState(() {
                  treatments.add(TreatmentReminder(
                    name: name,
                    dose: dose,
                    frequency: frequency,
                    addedDate: DateTime.now(),
                  ));
                });
                await saveTreatments();
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(t('treatment_added'))),
                );
              }
            },
            child: Text(t('add_treatment')),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditTreatmentDialog(int index) async {
    final _formKey = GlobalKey<FormState>();
    String name = treatments[index].name;
    String dose = treatments[index].dose;
    String frequency = treatments[index].frequency;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t('edit_treatment')),
        content: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: name,
                  decoration: _inputDecoration(t('treatment_name')),
                  validator: (val) =>
                  val == null || val.isEmpty ? t('please_enter_name') : null,
                  onChanged: (val) => name = val,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: dose,
                  decoration: _inputDecoration(t('dose')),
                  validator: (val) =>
                  val == null || val.isEmpty ? t('please_enter_dose') : null,
                  onChanged: (val) => dose = val,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: frequency,
                  decoration: _inputDecoration(t('frequency')),
                  validator: (val) =>
                  val == null || val.isEmpty ? t('please_enter_frequency') : null,
                  onChanged: (val) => frequency = val,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t('cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_formKey.currentState!.validate()) {
                setState(() {
                  treatments[index] = TreatmentReminder(
                    name: name,
                    dose: dose,
                    frequency: frequency,
                    addedDate: treatments[index].addedDate,
                  );
                });
                await saveTreatments();
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(t('treatment_updated'))),
                );
              }
            },
            child: Text(t('save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: Image(
            image: AssetImage('assets/images/login.png'),
            fit: BoxFit.cover,
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            title: Text(
              t('treatment_reminder'),
              style: const TextStyle(
                color: Colors.white,
                shadows: [
                  Shadow(
                    blurRadius: 4,
                    color: Colors.black54,
                    offset: Offset(2, 2),
                  ),
                ],
              ),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                if (treatments.isEmpty)
                  Text(
                    t('no_treatments'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      shadows: [
                        Shadow(
                            offset: Offset(1, 1),
                            blurRadius: 3,
                            color: Colors.black54)
                      ],
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    itemCount: treatments.length,
                    itemBuilder: (context, index) {
                      final treatment = treatments[index];
                      return Card(
                        color: Colors.white70,
                        child: ListTile(
                          title: Text(treatment.name,
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${treatment.dose}, ${treatment.frequency}'),
                              const SizedBox(height: 4),
                              Text(
                                '${t('added_on')}: ${_dateFormat.format(treatment.addedDate)}',
                                style: const TextStyle(
                                    fontSize: 12, fontStyle: FontStyle.italic),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () => _showEditTreatmentDialog(index),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () async {
                                  setState(() {
                                    treatments.removeAt(index);
                                  });
                                  await saveTreatments();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(t('treatment_deleted'))),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // ✅ Bouton déplacé au-dessus de la barre de navigation
                Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).padding.bottom + 16,
                    top: 16,
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ElevatedButton.icon(
                      onPressed: _showAddTreatmentDialog,
                      icon: const Icon(Icons.add),
                      label: Text(t('add_treatment')),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
