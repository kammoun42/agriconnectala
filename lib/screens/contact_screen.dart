import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Si tu n'utilises pas, retire cette ligne et adapte

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // On met appBar transparente pour laisser voir le background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Contact Us '),
        centerTitle: true,
      ),
      extendBodyBehindAppBar: true, // Pour que le body monte derrière l'appbar
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/login.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.85),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SODIAS is a Tunisian company founded in 2024 in Sfax, specializing in development, industry, and automation. '
                        'It stands out for its expertise in the design and manufacturing of electronic boards, the development of innovative IoT solutions, '
                        'as well as wiring and the construction of electrical cabinets. Thanks to technical know-how and an innovation-driven approach, '
                        'SODIAS offers comprehensive solutions tailored to the needs of modern businesses, combining performance and reliability',
                    style: GoogleFonts.playfairDisplay( // ou une autre police si tu préfères
                      fontSize: 18,
                      height: 1.5,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Example of our products ',
                    style: GoogleFonts.robotoSlab(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.green[800],
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Ligne avec 2 images côte à côte
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildProductImage('assets/images/exemple1.png'),
                      _buildProductImage('assets/images/exemple2.png'),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // Contact infos avec icônes
                  Row(
                    children: const [
                      Icon(Icons.phone, color: Colors.green),
                      SizedBox(width: 10),
                      Text('+216 53 434 499', style: TextStyle(fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: const [
                      Icon(Icons.email, color: Colors.green),
                      SizedBox(width: 10),
                      Text('sodiax@gmail.com', style: TextStyle(fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: const [
                      Icon(Icons.location_on, color: Colors.green),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Saltnia Km 3 Poudrière 2 Industrial Zone, Sfax, Tunisia',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductImage(String assetPath) {
    return Container(
      width: 140,
      height: 120,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 6,
            offset: Offset(2, 3),
          )
        ],
        image: DecorationImage(
          image: AssetImage(assetPath),
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
