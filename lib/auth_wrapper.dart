import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_page.dart';
import 'patient_home.dart';
import 'doctor_home.dart';
import 'caregiver_home.dart';
import 'daily_schedule_page.dart';
import 'caregiver_dashboard_page.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasData) {
          // User is authenticated, now fetch their role
          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('users').doc(snapshot.data!.uid).get(),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (userSnapshot.hasError || !userSnapshot.hasData || !userSnapshot.data!.exists) {
                // If there's an error or no data, default to somewhere or show an error
                return const Scaffold(
                  body: Center(
                    child: Text('Erro: Dados do utilizador não encontrados.'),
                  ),
                );
              }

              final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
              final role = userData?['role'] as String?;

              if (role == 'Doctor') {
                return const DoctorHomePage();
              } else if (role == 'Caregiver') {
                return const CaregiverDashboardPage();
              } else {
                return const DailySchedulePage(); // agora paciente é redirecionado para o daily schedule ao fazer login
              }
            },
          );
        }

        return const LoginPage();
      },
    );
  }
}
