import 'package:agriconnect1/screens/signin_screen.dart';
import 'package:agriconnect1/screens/signup_screen.dart';
import 'package:flutter/material.dart';


import '../widgets/custom_scaffold.dart';
import '../widgets/welcome_button.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomScaffold(
      child: Column(
        children: [
          Flexible(
              flex: 8,
              child: Container(
                padding: const EdgeInsets.only(
                  top: 0,     // espace en haut
                  left: 40.0,   // espace à gauche
                  right: 40.0,  // espace à droite
                  bottom: 110,    // tu peux aussi mettre un espace en bas
                ),
                child: Center(
                  child: RichText(
                    textAlign: TextAlign.center,
                    text: const TextSpan(
                      children: [
                        TextSpan(
                            text: 'WELCOME\n',
                            style: TextStyle(
                              fontSize: 48.0,              // Taille proche de SODIAS
                              fontWeight: FontWeight.bold, // Équivalent du style gras
                              fontFamily: 'BebasNeue',     // Ou 'Anton', 'Oswald', selon ce que tu ajoutes
                              letterSpacing: 1.5, color: Colors.black,
                            )),
                      ],
                    ),
                  ),
                ),
              )),
          Flexible(
            flex: 1,
            child: Align(
              alignment: Alignment.bottomRight,
              child: Row(
                children: [
                  const Expanded(
                    child: WelcomeButton(
                      buttonText: 'Sign in',
                      onTap: SignInScreen(),
                      color: Colors.transparent,
                      textColor: Colors.white,
                    ),
                  ),
                  Expanded(
                    child: WelcomeButton(
                      buttonText: 'Sign up',
                      onTap: const SignUpScreen(),
                      color: Colors.white,
                      textColor: Colors.black ,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}