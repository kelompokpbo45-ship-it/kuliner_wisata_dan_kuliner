import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late GoogleMapController mapController;
  Set<Marker> _markers = {};

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
    _setMarkers();
  }

  void _setMarkers() {
    setState(() {
      _markers = DataSource.listWisata.map((w) {
        return Marker(
          markerId: MarkerId(w.nama),
          position: LatLng(w.lat, w.lng),
          infoWindow: InfoWindow(title: w.nama, snippet: w.deskripsi),
          onTap: () => _launchGoogleMaps(w.lat, w.lng, w.nama),
        );
      }).toSet();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta Wisata Jiput'),
        backgroundColor: const Color(0xFF1B5E20),
      ),
      body: FutureBuilder<bool>(
        future: _checkMapsAvailability(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasData && snapshot.data == true) {
            return Column(
              children: [
                Expanded(
                  flex: 2,
                  child: GoogleMap(
                    onMapCreated: _onMapCreated,
                    initialCameraPosition: const CameraPosition(
                      target: LatLng(-6.3000, 105.8000),
                      zoom: 12.0,
                    ),
                    markers: _markers,
                    myLocationEnabled: true,
                    zoomControlsEnabled: false,
                    compassEnabled: true,
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    color: Colors.grey[100],
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lokasi Wisata Jiput',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView.builder(
                            itemCount: DataSource.listWisata.length,
                            itemBuilder: (context, index) {
                              final w = DataSource.listWisata[index];
                              return Card(
                                elevation: 0,
                                margin: const EdgeInsets.only(bottom: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: ListTile(
                                  title: Text(w.nama),
                                  subtitle:
                                      Text('${w.jamBuka}\n${w.hargaTiket}'),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.open_in_new_rounded),
                                    color: const Color(0xFF2196F3),
                                    onPressed: () => _launchGoogleMaps(
                                      w.lat,
                                      w.lng,
                                      w.nama,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          } else {
            return _buildFallbackMap();
          }
        },
      ),
    );
  }

  Future<bool> _checkMapsAvailability() async {
    return !kIsWeb;
  }

  Future<void> _launchGoogleMaps(double lat, double lng, String name) async {
    final uri =
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak dapat membuka Google Maps untuk $name.'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Widget _buildFallbackMap() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Peta Wisata Jiput',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Google Maps tidak tersedia di tampilan ini. Gunakan daftar lokasi di bawah untuk membuka posisi di Google Maps.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: DataSource.listWisata.length,
              itemBuilder: (context, index) {
                final w = DataSource.listWisata[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    title: Text(w.nama),
                    subtitle:
                        Text('${w.deskripsi}\nKoordinat: ${w.lat}, ${w.lng}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.map_rounded),
                      color: const Color(0xFF1B5E20),
                      onPressed: () => _launchGoogleMaps(
                        w.lat,
                        w.lng,
                        w.nama,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
