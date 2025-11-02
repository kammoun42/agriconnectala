import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../global/config.dart';
import '../user_auth/api_auth_implementation/device_service.dart';
import 'profile_screen.dart';
import 'contact_screen.dart';
import 'treatment_reminders_screen.dart';
import 'analysis_screen.dart';
import 'localization_provider.dart';
import 'smart_irrigation_advisor_screen.dart';
import 'chatbot_screen.dart'; // 👈 Import du chatbot

class Schedule {
  Map<String, bool> days;
  TimeOfDay startTime;
  int durationMinutes;

  Schedule({
    required this.days,
    required this.startTime,
    required this.durationMinutes,
  });

  bool isActiveNow(DateTime now) {
    final weekdayNames = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    String today = weekdayNames[now.weekday - 1];
    if (days[today] != true) return false;
    return startTime.hour == now.hour && startTime.minute == now.minute;
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isManualMode = true;
  int numberOfValves = 1;
  int numberOfPumps = 1;

  List<bool> valveStates = [false];
  List<bool> pumpStates = [false];

  List<List<Schedule>> valveSchedules = [[]];
  List<List<Schedule>> pumpSchedules = [[]];

  double frequency = 50.0;
  Timer? frequencyMonitorTimer;
  int lowFrequencyDuration = 0;

  final DeviceService deviceService = DeviceService();

  @override
  void initState() {
    super.initState();
    startFrequencyMonitoring();
  }

  @override
  void dispose() {
    frequencyMonitorTimer?.cancel();
    super.dispose();
  }

  void checkAllSchedules() {
    DateTime now = DateTime.now();

    for (int i = 0; i < numberOfValves; i++) {
      for (Schedule sched in valveSchedules[i]) {
        if (sched.isActiveNow(now) && !valveStates[i]) {
          setState(() => valveStates[i] = true);
          deviceService.sendCommand('VALVE${i + 1}_ON');
          Future.delayed(Duration(minutes: sched.durationMinutes), () {
            setState(() => valveStates[i] = false);
            deviceService.sendCommand('VALVE${i + 1}_OFF');
          });
        }
      }
    }

    for (int i = 0; i < numberOfPumps; i++) {
      for (Schedule sched in pumpSchedules[i]) {
        if (sched.isActiveNow(now) && !pumpStates[i]) {
          setState(() => pumpStates[i] = true);
          deviceService.sendCommand('PUMP${i + 1}_ON');
          Future.delayed(Duration(minutes: sched.durationMinutes), () {
            setState(() => pumpStates[i] = false);
            deviceService.sendCommand('PUMP${i + 1}_OFF');
          });
        }
      }
    }
  }

  void startFrequencyMonitoring() {
    frequencyMonitorTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!isManualMode) checkAllSchedules();

      if (frequency < 10)
        lowFrequencyDuration += 10;
      else
        lowFrequencyDuration = 0;

      if (lowFrequencyDuration >= 300) {
        bool anyPumpActive = pumpStates.any((p) => p);
        if (anyPumpActive) {
          setState(() {
            for (int i = 0; i < pumpStates.length; i++) {
              pumpStates[i] = false;
              deviceService.sendCommand('PUMP${i + 1}_OFF');
            }
          });
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Arrêt des pompes pour basse fréquence !'),
              backgroundColor: Colors.red));
        }
        lowFrequencyDuration = 0;
      }
    });
  }

  void _logout() => Navigator.pushReplacementNamed(context, '/welcome');

  String t(String key) =>
      Provider.of<LocalizationProvider>(context, listen: true).translate(key);

  Widget _dashboardItem(String label, String value) => Column(
    children: [
      Text(value,
          style:
          const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      Text(label, style: const TextStyle(fontSize: 12))
    ],
  );

  Widget _buildDashboard() {
    int openValves = valveStates.where((v) => v).length;
    int openPumps = pumpStates.where((p) => p).length;

    return Card(
        color: Colors.white.withOpacity(0.9),
        margin: const EdgeInsets.symmetric(vertical: 10),
        child: Padding(
            padding: const EdgeInsets.all(16),
            child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('dashboard'),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _dashboardItem(t('Pressure'), "1013.25 hPa"),
                _dashboardItem(t('Frequency'), "${frequency.toStringAsFixed(1)} Hz"),
              ]),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _dashboardItem(t('active_valves'), "$openValves/$numberOfValves"),
                _dashboardItem(t('active_pumps'), "$openPumps/$numberOfPumps"),
              ]),
            ])));
  }

  Widget _buildManualControlList(
      String label, int count, List<bool> states, void Function(int) toggle,
      {required bool isValve}) {
    return Column(
      children: List.generate(count, (i) {
        return Card(
          color: Colors.white70,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$label ${i + 1}'),
                Switch(
                  value: states[i],
                  onChanged: (_) {
                    final newState = !states[i];
                    setState(() => states[i] = newState);

                    if (isValve) {
                      deviceService.sendCommand(
                          newState ? 'VALVE${i + 1}_ON' : 'VALVE${i + 1}_OFF');
                    } else {
                      deviceService.sendCommand(
                          newState ? 'PUMP${i + 1}_ON' : 'PUMP${i + 1}_OFF');
                    }
                  },
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildScheduleEditor(List<Schedule> schedules, String label) {
    return Column(
      children: [
        ...List.generate(schedules.length, (i) {
          final sched = schedules[i];
          return Card(
            child: ExpansionTile(
              title: Text("$label - ${t('schedule')} ${i + 1}"),
              children: [
                Wrap(
                  spacing: 5,
                  children: sched.days.keys.map((day) {
                    return FilterChip(
                      label: Text(day),
                      selected: sched.days[day] ?? false,
                      onSelected: (val) {
                        setState(() => sched.days[day] = val);
                      },
                    );
                  }).toList(),
                ),
                ListTile(
                  title: Text("Heure: ${sched.startTime.format(context)}"),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final newTime = await showTimePicker(
                      context: context,
                      initialTime: sched.startTime,
                    );
                    if (newTime != null) {
                      setState(() => sched.startTime = newTime);
                    }
                  },
                ),
                ListTile(
                  title: Text("Durée: ${sched.durationMinutes} min"),
                  trailing: const Icon(Icons.timer),
                  onTap: () async {
                    final ctrl = TextEditingController(
                        text: sched.durationMinutes.toString());
                    final newDur = await showDialog<int>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text("Durée en minutes"),
                        content: TextField(
                            controller: ctrl,
                            keyboardType: TextInputType.number),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text("Annuler")),
                          TextButton(
                              onPressed: () => Navigator.pop(
                                  context, int.tryParse(ctrl.text)),
                              child: const Text("OK")),
                        ],
                      ),
                    );
                    if (newDur != null) {
                      setState(() => sched.durationMinutes = newDur);
                    }
                  },
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() => schedules.removeAt(i));
                  },
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label:
                  const Text("Supprimer", style: TextStyle(color: Colors.red)),
                )
              ],
            ),
          );
        }),
        TextButton.icon(
          onPressed: () {
            setState(() => schedules.add(Schedule(
              days: {
                "Lun": false,
                "Mar": false,
                "Mer": false,
                "Jeu": false,
                "Ven": false,
                "Sam": false,
                "Dim": false
              },
              startTime: TimeOfDay.now(),
              durationMinutes: 10,
            )));
          },
          icon: const Icon(Icons.add),
          label: Text(t('add_schedule')),
        )
      ],
    );
  }

  Widget _buildAddRemoveRow({required bool isValve}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ElevatedButton.icon(
          onPressed: () => setState(() {
            if (isValve) {
              numberOfValves++;
              valveStates.add(false);
              valveSchedules.add([]);
            } else {
              numberOfPumps++;
              pumpStates.add(false);
              pumpSchedules.add([]);
            }
          }),
          icon: const Icon(Icons.add),
          label: Text(isValve ? t('add_valve') : t('add_pump')),
        ),
        const SizedBox(width: 10),
        ElevatedButton.icon(
          onPressed: () => setState(() {
            if (isValve && numberOfValves > 0) {
              numberOfValves--;
              valveStates.removeLast();
              valveSchedules.removeLast();
            } else if (!isValve && numberOfPumps > 0) {
              numberOfPumps--;
              pumpStates.removeLast();
              pumpSchedules.removeLast();
            }
          }),
          icon: const Icon(Icons.remove),
          label: Text(isValve ? t('delete_valve') : t('delete_pump')),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final locProvider = Provider.of<LocalizationProvider>(context);

    return Scaffold(
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: Column(
          children: [
            const SizedBox(height: 50),
            ListTile(
              leading: const Icon(Icons.person, color: Colors.black),
              title: Text(t('profile'),
                  style: const TextStyle(
                      color: Colors.black,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.contact_mail, color: Colors.black),
              title: Text(t('contact_us'),
                  style: const TextStyle(color: Colors.black, fontSize: 18)),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ContactScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.medical_services, color: Colors.black),
              title: Text(t('treatment_reminder'),
                  style: const TextStyle(color: Colors.black, fontSize: 18)),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TreatmentRemindersScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.water_drop, color: Colors.black),
              title: const Text("Smart Irrigation Advisor",
                  style: TextStyle(color: Colors.black, fontSize: 18)),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SmartIrrigationAdvisorScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.language, color: Colors.black),
              title: Text(t('change_language'),
                  style: const TextStyle(color: Colors.black, fontSize: 18)),
              onTap: () {
                showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(t('select_language')),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ListTile(
                            title: Text(t('french')),
                            onTap: () {
                              locProvider.load(const Locale('fr'));
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(t('language_changed_french'))));
                            },
                          ),
                          ListTile(
                            title: Text(t('english')),
                            onTap: () {
                              locProvider.load(const Locale('en'));
                              Navigator.of(context).pop();
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(t('language_changed_english'))));
                            },
                          ),
                        ],
                      ),
                    ));
              },
            ),
            const Spacer(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.black),
              title: Text(t('logout'),
                  style: const TextStyle(color: Colors.black, fontSize: 18)),
              onTap: _logout,
            ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
              image: AssetImage('assets/images/login.png'), fit: BoxFit.cover),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Builder(
                      builder: (context) => IconButton(
                          icon: const Icon(Icons.menu, color: Colors.white),
                          onPressed: () => Scaffold.of(context).openDrawer())),
                  const Text('AGRICONNECT',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 10),
              _buildDashboard(),
              const SizedBox(height: 10),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("${t('mode')} :",
                        style:
                        const TextStyle(fontSize: 16, color: Colors.white)),
                    Switch(
                      value: isManualMode,
                      activeColor: Colors.grey,
                      inactiveTrackColor: Colors.grey.shade300,
                      inactiveThumbColor: Colors.grey.shade600,
                      onChanged: (v) => setState(() => isManualMode = v),
                    ),
                    Text(isManualMode ? t('manual') : t('automatic'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // --- Vannes ---
              Container(
                decoration: BoxDecoration(
                  color: Colors.white70,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    isManualMode
                        ? _buildManualControlList(t('valve'), numberOfValves,
                        valveStates, (i) => setState(() => valveStates[i] = !valveStates[i]),
                        isValve: true)
                        : Column(
                      children: List.generate(numberOfValves, (i) {
                        return Column(
                          children: [
                            Card(
                              child: ListTile(title: Text('${t('valve')} ${i + 1}')),
                            ),
                            _buildScheduleEditor(valveSchedules[i],
                                "${t('valve')} ${i + 1}"),
                          ],
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _buildAddRemoveRow(isValve: true),
              const SizedBox(height: 20),
              // --- Pompes ---
              Container(
                decoration: BoxDecoration(
                  color: Colors.white70,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    isManualMode
                        ? _buildManualControlList(t('pump'), numberOfPumps,
                        pumpStates, (i) => setState(() => pumpStates[i] = !pumpStates[i]),
                        isValve: false)
                        : Column(
                      children: List.generate(numberOfPumps, (i) {
                        return Column(
                          children: [
                            Card(
                              child: ListTile(title: Text('${t('pump')} ${i + 1}')),
                            ),
                            _buildScheduleEditor(pumpSchedules[i],
                                "${t('pump')} ${i + 1}"),
                          ],
                        );
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _buildAddRemoveRow(isValve: false),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => AnalysisScreen())),
                icon: const Icon(Icons.analytics),
                label: Text(t('access_analyses')),
              ),
            ],
          ),
        ),
      ),
      // 👇 Bouton flottant du chatbot
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ChatScreen()),
          );
        },
        backgroundColor: Colors.white, // couleur du bouton
        child: ClipOval(
          child: Image.asset(
            'assets/images/chatboot.png',
            width: 60,  // taille de l'image
            height: 60,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
