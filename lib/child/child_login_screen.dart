import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:women_safety_app/components/PrimaryButton.dart';
import 'package:women_safety_app/components/SecondaryButton.dart';
import 'package:women_safety_app/components/custom_textfield.dart';
import 'package:women_safety_app/child/child_register.dart';
import 'package:women_safety_app/db/share_pref.dart';
import 'package:women_safety_app/child/bottom_screens/child_home_page.dart';
import 'package:women_safety_app/parent/parent_home_screen.dart';
import 'package:women_safety_app/parent/parent_register.dart';
import 'package:women_safety_app/utils/contants.dart';

class LoginScreen extends StatefulWidget {
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isPasswordShown = true;
  final _formKey = GlobalKey<FormState>();
  final _formData = Map<String, Object>();
  bool isLoading = false;

  Future<void> _onSubmit() async {
    _formKey.currentState!.save();
    if (!mounted) {
      return;
    }
    setState(() {
      isLoading = true;
    });
    try {
      final UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
            email: _formData['email'].toString(),
            password: _formData['password'].toString(),
          );
      final user = userCredential.user;
      if (user == null) {
        throw StateError('Authentication completed without a user account.');
      }
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = profile.data();
      final type = data?['type'];
      if (type != 'child' && type != 'parent') {
        throw StateError('The account profile is missing a valid user role.');
      }

      await MySharedPreference.saveUserType(type as String);
      final guardianEmail = data?['guardianEmail'];
      if (type == 'child' && guardianEmail is String) {
        await MySharedPreference.saveGuardianEmail(user.uid, guardianEmail);
      }
      if (!mounted) {
        return;
      }
      final nextScreen = type == 'parent'
          ? const ParentHomeScreen()
          : const HomeScreen();
      await Navigator.of(context).pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(builder: (_) => nextScreen),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => isLoading = false);
      print('Firebase Auth Error Code: ${e.code}');

      if (e.code == 'user-not-found') {
        dialogueBox(context, 'No user found for that email.');
      } else if (e.code == 'wrong-password') {
        dialogueBox(context, 'Wrong password provided for that user.');
      } else if (e.code == 'invalid-credential') {
        dialogueBox(context, 'Invalid email or password.');
      } else {
        // Catches all other Firebase errors (network failure, disabled account, etc.)
        dialogueBox(context, e.message ?? 'Authentication error occurred.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        dialogueBox(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Stack(
            children: [
              isLoading
                  ? progressIndicator(context)
                  : SingleChildScrollView(
                      child: Column(
                        children: [
                          // Header & Image
                          Container(
                            height: MediaQuery.of(context).size.height * 0.3,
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
                                Transform.scale(
                                  scale: 1.3,
                                  child: Image.asset(
                                    'assets/login.png',
                                    height: 100,
                                    width: 100,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Container(
                            height: MediaQuery.of(context).size.height * 0.4,
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  CustomTextfield(
                                    hintText: "Enter E-mail",
                                    textInputAction: TextInputAction.next,
                                    keyboardtype: TextInputType.emailAddress,
                                    prefix: Icon(Icons.mail_rounded),
                                    onsave: (email) {
                                      _formData['email'] = email ?? "";
                                    },
                                    validate: (email) {
                                      if (email!.isEmpty ||
                                          email.length < 3 ||
                                          !email.contains("@")) {
                                        return 'Enter Correct E-mail';
                                      }
                                      return null;
                                    },
                                  ),
                                  CustomTextfield(
                                    hintText: "Enter Password",
                                    isPassword: !isPasswordShown, // Obscure text when isPasswordShown is false
                                    prefix: Icon(Icons.vpn_key_rounded),
                                    onsave: (password) {
                                      _formData['password'] = password ?? "";
                                    },
                                    validate: (password) {
                                      if (password!.isEmpty ||
                                          password.length < 7) {
                                        return 'Enter Correct Password';
                                      }
                                      return null;
                                    },
                                    suffix: IconButton(
                                      onPressed: () {
                                        setState(() {
                                          isPasswordShown = !isPasswordShown;
                                        });
                                      },
                                      icon: isPasswordShown
                                          ? Icon(Icons.visibility)
                                          : Icon(Icons.visibility_off),
                                    ),
                                  ),
                                  PrimaryButton(
                                    title: 'LOGIN',
                                    onPressed: () {
                                      if (_formKey.currentState!.validate()) {
                                        _onSubmit();
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),

                          Container(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Forgot Password? ',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Color.fromARGB(255, 200, 88, 125),
                                  ),
                                ),
                                Secondarybutton(
                                  title: 'click here',
                                  onPressed: () {},
                                ),
                              ],
                            ),
                          ),

                          // Register New User
                          Secondarybutton(
                            title: 'Register as Child',
                            onPressed: () {
                              goTo(context, RegisterChildScreen());
                            },
                          ),
                          Secondarybutton(
                            title: 'Register as Parent',
                            onPressed: () {
                              goTo(context, RegisterParentScreen());
                            },
                          ),
                        ],
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
