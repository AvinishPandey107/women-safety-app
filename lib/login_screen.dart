import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:women_safety_app/components/PrimaryButton.dart';
import 'package:women_safety_app/components/SecondaryButton.dart';
import 'package:women_safety_app/components/custom_textfield.dart';
import 'package:women_safety_app/utils/contants.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Text(
                "USER LOGIN",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color.fromARGB(255, 213, 81, 125),
                ),
              ),
              Image.asset('assets/login.png', height: 220, width: 100),
              CustomTextfield(
                hintText: "Enter Name",
                prefix: Icon(Icons.person),
              ),
              CustomTextfield(
                hintText: "Enter Password",
                prefix: Icon(Icons.person),
              ),
              PrimaryButton(title: 'REGISTER', onPressed: () {}),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Forgot Password?',
                    style: TextStyle(
                      fontSize: 20,
                      color: Color.fromARGB(255, 200, 88, 125),
                    ),
                  ),
                  Secondarybutton(title: 'click here', onPressed: () {}),
                ],
              ),
              Secondarybutton(title: 'Register new User', onPressed: () {}),
            ],
          ),
        ),
      ),
    );
  }
}
