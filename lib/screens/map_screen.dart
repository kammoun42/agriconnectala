import 'dart:convert';

import 'package:agriconnect1/models/weather.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  MapController mapController = MapController();
  TextEditingController searchController = TextEditingController();
  LatLng? initPoint;
  LatLng? searchedPoint;
  LatLng? selectedLocation;
  bool loading = true;
  List<String> suggestions = [];
  bool showSuggestions = false;
  Weather? weather;

  @override
  void initState() {
    super.initState();
    initMap();
  }

  Future<void> initMap() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable location services.')),
      );
      setState(() => loading = false);
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => loading = false);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location permissions are permanently denied.'),
        ),
      );
      setState(() => loading = false);
      return;
    }

    if ((permission == LocationPermission.whileInUse) ||
        (permission == LocationPermission.always)) {
      setState(() {
        loading = false;
      });
      return;
    }
  }

  Future<void> getInitLocation() async {
    Position position = await Geolocator.getCurrentPosition();
    setState(() {
      initPoint = LatLng(position.latitude, position.longitude);
      selectedLocation = initPoint;
    });
    if (initPoint != null) {
      mapController.move(initPoint!, 15);
    }
  }


  void openWeatherDialog(BuildContext context, Weather weather) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Weather Info',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.wb_sunny,
                    color: Colors.orangeAccent,
                    size: 40,
                  ),
                  SizedBox(width: 10),
                  Text(
                    '${weather.temp.toStringAsFixed(1)}°C',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              SizedBox(height: 10),

              // Description
              Text(
                weather.description,
                style: TextStyle(fontSize: 18, fontStyle: FontStyle.italic),
              ),
              SizedBox(height: 10),

              // Other Info
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Icon(Icons.water_drop, color: Colors.blue),
                      SizedBox(height: 5),
                      Text('${weather.humidity}%'),
                      Text('Humidity'),
                    ],
                  ),
                  Column(
                    children: [
                      Icon(Icons.air, color: Colors.grey),
                      SizedBox(height: 5),
                      Text('${weather.windSpeed} m/s'),
                      Text('Wind'),
                    ],
                  ),
                  Column(
                    children: [
                      Icon(Icons.speed, color: Colors.redAccent),
                      SizedBox(height: 5),
                      Text('${weather.pressure} hPa'),
                      Text('Pressure'),
                    ],
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close'),
            ),
          ],
        );
      },
    );
  }
  Future<void> selectSuggestion(String suggestion) async {
    searchController.text = suggestion;
    setState(() {
      showSuggestions = false;
    });

    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=$suggestion&format=json&limit=1',
    );

    final response = await http.get(url, headers: {
      'User-Agent' : 'agriConnect/v1'
    });

    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      if (data.isNotEmpty) {
        final lat = double.parse(data[0]['lat']);
        final lon = double.parse(data[0]['lon']);
        final newPoint = LatLng(lat, lon);

        setState(() {
          searchedPoint = newPoint;
          selectedLocation = searchedPoint;
        });

        mapController.move(newPoint, 15);
      }
    }
  }


  Future<void> fetchSuggestions(String query) async {
    if (query.isEmpty) {
      setState(() {
        suggestions = [];
        showSuggestions = false;
      });
      return;
    }

    final url = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5',
    );

    final response = await http.get(url, headers: {
    'User-Agent' : 'agriConnect/v1'
    });

    if (response.statusCode == 200) {
      final List data = json.decode(response.body);
      setState(() {
        suggestions = data.map<String>((place) => place['display_name'] as String).toList();
        showSuggestions = suggestions.isNotEmpty;
      });
    }
  }

  Future<void> fetchWeather(LatLng? location) async {
    if(location == null){
      showDialog(context: context, builder: (context) => AlertDialog(
        content: Text('please choose location'),
      ),);
      return;
    }
    final url = Uri.parse(
      'https://api.openweathermap.org/data/2.5/weather?lat=${location.latitude}&lon=${location.longitude}&units=metric&appid=c79107663bc04105be0f6dfd1a03d5bd',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final  data = json.decode(response.body);
      print(data);
      weather = Weather.fromJson(data);
     print(weather);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Map Screen')),
      floatingActionButton: SpeedDial(
        animatedIcon: AnimatedIcons.menu_close,
        children: [
          SpeedDialChild(
            onTap: ()=> getInitLocation(),
            backgroundColor: Colors.blue,
            child: Icon(Icons.my_location),
          ),
          SpeedDialChild(
            onTap: () async {
              await fetchWeather(selectedLocation);
              if(weather !=null) {
                openWeatherDialog(context,weather!);
              }
            },
            backgroundColor: Colors.yellow,
            child: Icon(Icons.cloud_outlined),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: initPoint ?? LatLng(0, 0),
              initialZoom: 13,
              minZoom: 2,
              maxZoom: 18,
              onTap: (tapPosition, point) {
                setState(() {
                  searchedPoint = point;
                  selectedLocation = searchedPoint;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              ),
              MarkerLayer(
                markers: [
                  if (initPoint != null)
                    Marker(
                      point: initPoint!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                  if (searchedPoint != null)
                    Marker(
                      point: searchedPoint!,
                      width: 80,
                      height: 80,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.red,
                        size: 40,
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Column(
              children: [
                TextFormField(
                  controller: searchController,
                  decoration: InputDecoration(
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.black)
                    ),
                    disabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.black)
                    ),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.black)
                    ),
                    hintText: 'Search for location',
                    hintStyle: TextStyle(color: Colors.black),
                    fillColor: Colors.white,
                    filled: true,
                  ),
                  onChanged: (value) {
                    fetchSuggestions(value);
                  },

                ),
                if (showSuggestions)
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: suggestions.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          title: Text(suggestions[index]),
                          onTap: () => selectSuggestion(suggestions[index]),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
