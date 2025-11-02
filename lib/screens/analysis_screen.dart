import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../global/constants.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  bool isLoading = true;
  List<Map<String, dynamic>> valves = [];
  List<Map<String, dynamic>> pumps = [];

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  /// 🔹 Récupération des données depuis le backend
  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(Uri.parse('${baseUrl}/analysis'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        List<Map<String, dynamic>> v = [];
        List<Map<String, dynamic>> p = [];

        for (var item in data) {
          if (item['deviceName'] == null || item['action'] == null || item['timestamp'] == null) continue;
          final name = item['deviceName'].toString().toLowerCase();
          final action = item['action'].toString().toUpperCase();
          final time = DateTime.tryParse(item['timestamp']);
          if (time == null) continue;

          if (name.contains('valve')) v.add({'name': name, 'time': time, 'action': action});
          else if (name.contains('pump')) p.add({'name': name, 'time': time, 'action': action});
        }

        setState(() {
          valves = v;
          pumps = p;
          isLoading = false;
        });
      } else {
        debugPrint("Erreur serveur: ${response.statusCode}");
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Erreur fetchData: $e");
      setState(() => isLoading = false);
    }
  }

  /// 🔹 Filtrer les données pour 1 heure avant et 1 heure après maintenant
  List<Map<String, dynamic>> filterWindow(List<Map<String, dynamic>> logs) {
    final now = DateTime.now();
    final start = now.subtract(const Duration(hours: 1));
    final end = now.add(const Duration(hours: 1));
    return logs.where((log) => log['time'].isAfter(start) && log['time'].isBefore(end)).toList();
  }

  /// 🔹 Extraire la liste unique de devices
  List<String> getUniqueDevices(List<Map<String, dynamic>> logs) {
    final Set<String> deviceSet = {};
    for (var log in logs) {
      deviceSet.add(log['name']);
    }
    return deviceSet.toList()..sort();
  }

  /// 🔹 Regrouper les logs par appareil
  Map<String, List<Map<String, dynamic>>> groupByDevice(List<Map<String, dynamic>> logs) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var log in logs) {
      final name = log['name'];
      grouped.putIfAbsent(name, () => []);
      grouped[name]!.add(log);
    }
    return grouped;
  }

  /// 🔹 Construire les lignes du graphique pour chaque appareil
  List<LineChartBarData> buildDeviceLines(Map<String, List<Map<String, dynamic>>> groupedLogs, List<String> devices, List<Color> colors) {
    List<LineChartBarData> lines = [];
    final now = DateTime.now();
    final startTime = now.subtract(const Duration(hours: 1));
    final endTime = now.add(const Duration(hours: 1));

    for (int index = 0; index < devices.length; index++) {
      final device = devices[index];
      final logs = groupedLogs[device] ?? [];
      logs.sort((a, b) => a['time'].compareTo(b['time']));
      List<FlSpot> spots = [];
      DateTime lastTime = startTime;
      double y = index.toDouble();

      for (var log in logs) {
        double xStart = lastTime.difference(startTime).inMinutes / 60.0;
        double xEnd = log['time'].difference(startTime).inMinutes / 60.0;

        spots.add(FlSpot(xStart, y));
        spots.add(FlSpot(xEnd, y));

        if (log['action'] == 'ON') spots.add(FlSpot(xEnd, y + 0.8));
        else spots.add(FlSpot(xEnd, y));

        lastTime = log['time'];
      }

      double xEnd = endTime.difference(startTime).inMinutes / 60.0;
      if (logs.isNotEmpty && logs.last['action'] == 'ON') {
        spots.add(FlSpot(lastTime.difference(startTime).inMinutes / 60.0, y + 0.8));
        spots.add(FlSpot(xEnd, y + 0.8));
      } else {
        spots.add(FlSpot(lastTime.difference(startTime).inMinutes / 60.0, y));
        spots.add(FlSpot(xEnd, y));
      }

      lines.add(LineChartBarData(
        spots: spots,
        isCurved: false,
        color: colors[index % colors.length],
        barWidth: 6,
        dotData: FlDotData(show: false),
      ));
    }

    return lines;
  }

  /// 🔹 Construire le graphique
  Widget buildChart(String title, List<Map<String, dynamic>> logs, List<Color> colors) {
    final filteredLogs = filterWindow(logs);
    if (filteredLogs.isEmpty) return const SizedBox.shrink();

    final devices = getUniqueDevices(filteredLogs);
    final grouped = groupByDevice(filteredLogs);
    final lines = buildDeviceLines(grouped, devices, colors);

    List<Widget> legendWidgets = [];
    for (int i = 0; i < devices.length; i++) {
      legendWidgets.add(Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 16, height: 16, color: colors[i % colors.length]),
          const SizedBox(width: 4),
          Text(devices[i], style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 8),
        ],
      ));
    }

    final now = DateTime.now();
    final startTime = now.subtract(const Duration(hours: 1));

    return Card(
      color: Colors.white.withOpacity(0.9),
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(children: legendWidgets),
            const SizedBox(height: 10),
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.4, // 40% de la hauteur de l'écran
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: 2,
                  minY: -0.5,
                  maxY: devices.length.toDouble() - 0.5,
                  lineBarsData: lines,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          int idx = value.toInt();
                          if (idx >= 0 && idx < devices.length) {
                            return Text(devices[idx]);
                          }
                          return const SizedBox.shrink();
                        },
                        reservedSize: 80,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 0.5,
                        getTitlesWidget: (value, meta) {
                          final timeLabel = startTime.add(Duration(minutes: (value * 60).toInt()));
                          return Text(
                            "${timeLabel.hour.toString().padLeft(2, '0')}:${timeLabel.minute.toString().padLeft(2, '0')}",
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          );
                        },
                      ),
                    ),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    drawVerticalLine: true,
                    show: true,
                    drawHorizontalLine: false,
                    verticalInterval: 0.5,
                    getDrawingVerticalLine: (value) => FlLine(
                      color: Colors.grey.withOpacity(0.3),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: true, border: Border.all(color: Colors.black26)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final valveColors = [Colors.green, Colors.teal, Colors.lightGreen, Colors.greenAccent];
    final pumpColors = [Colors.blue, Colors.indigo, Colors.lightBlue, Colors.cyan];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("Analyses"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Image de fond
          Image.asset(
            'assets/images/login.png',
            fit: BoxFit.cover,
          ),
          // Overlay semi-transparent pour lisibilité
          Container(
            color: Colors.black.withOpacity(0.2),
          ),
          // Contenu scrollable
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
            padding: const EdgeInsets.only(top: kToolbarHeight + 16),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  buildChart("Vannes", valves, valveColors),
                  buildChart("Pompes", pumps, pumpColors),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.teal,
        onPressed: fetchData,
        child: const Icon(Icons.refresh),
      ),
    );
  }
}
