import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:women_safety_app/components/PrimaryButton.dart';
import 'package:women_safety_app/components/SecondaryButton.dart';
import 'package:women_safety_app/components/custom_textfield.dart';
import 'package:women_safety_app/child/child_login_screen.dart';
import 'package:women_safety_app/model/user_model.dart';
import 'package:women_safety_app/utils/contants.dart';

class RegisterChildScreen extends StatefulWidget {
  @override
  State<RegisterChildScreen> createState() => _RegisterChildScreenState();
}

class _RegisterChildScreenState extends State<RegisterChildScreen> {
  bool isPasswordShown = true;
  bool isretypePasswordShown = true;
  final _formKey = GlobalKey<FormState>();

  final _formData = Map<String, Object>();
  bool isLoading = false;

  _onSubmit() async {
    _formKey.currentState!.save();
    if (_formData['password'] != _formData['rpassword']) {
      dialogueBox(context, 'Password and re-Type Password should be equal');
    } else {
      progressIndicator(context);
      try {
        setState(() {
          isLoading = true;
        });
        UserCredential userCredential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
              email: _formData['cemail'].toString(),
              password: _formData['password'].toString(),
            );
        if (userCredential.user != null) {
          setState(() {
            isLoading = true;
          });
          final v = userCredential.user!.uid;
          DocumentReference<Map<String, dynamic>> db = FirebaseFirestore
              .instance
              .collection('users')
              .doc(v);
          final user = UserModel(
            name: _formData['name'].toString(),
            phone: _formData['phone'].toString(),
            childEmail: _formData['cemail'].toString(),
            guardianEmail: _formData['gemail'].toString(),
            id: v,
            type: 'child',
          );
          final jsonData = user.toJson();
          await db.set(jsonData).whenComplete(() {
            goTo(context, LoginScreen());
            setState(() {
              isLoading = true;
            });
          });
        }
      } on FirebaseAuthException catch (e) {
        setState(() {
          isLoading = true;
        });
        if (e.code == 'weak-password') {
          print('The password provided is to weak.');
          dialogueBox(context, 'The password provided is to weak.');
        } else if (e.code == 'email-already-in-use') {
          print('The account exists for that email');
          dialogueBox(context, 'The account exists for that email');
        }
      } catch (e) {
        print(e);
        setState(() {
          isLoading = true;
        });
        dialogueBox(context, e.toString());
      }
    }
    print(_formData['cemail']);
    print(_formData['password']);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Stack(
            children: [
              isLoading
                  ? progressIndicator(context)
                  : SingleChildScrollView(
                      child: Column(
                        children: [
                          Container(
                            height: MediaQuery.of(context).size.height * 0.35,
                            width: double.infinity,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Text(
                                  "REGISTER AS CHILD",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Color.fromARGB(255, 213, 81, 125),
                                  ),
                                ),
                                Image.asset(
                                  'assets/child_login.png',
                                  height: 250,
                                  width: 250,
                                  fit: BoxFit.contain,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            height: MediaQuery.of(context).size.height * 0.65,
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  CustomTextfield(
                                    hintText: "Enter Name",
                                    textInputAction: TextInputAction.next,
                                    keyboardtype: TextInputType.name,
                                    prefix: Icon(Icons.person_2_outlined),
                                    onsave: (name) {
                                      _formData['name'] = name ?? "";
                                    },
                                    validate: (name) {
                                      if (name!.isEmpty || name.length < 3) {
                                        return 'Enter Correct Name';
                                      }
                                      return null;
                                    },
                                  ),
                                  CustomTextfield(
                                    hintText: "Enter Phone Number",
                                    textInputAction: TextInputAction.next,
                                    keyboardtype: TextInputType.phone,
                                    prefix: Icon(Icons.phone_outlined),
                                    onsave: (phone) {
                                      _formData['phone'] = phone ?? "";
                                    },
                                    validate: (phone) {
                                      if (phone!.isEmpty || phone.length < 3) {
                                        return 'Enter Correct Phone Number';
                                      }
                                      return null;
                                    },
                                  ),

                                  CustomTextfield(
                                    hintText: "Enter E-mail",
                                    textInputAction: TextInputAction.next,
                                    keyboardtype: TextInputType.emailAddress,
                                    prefix: Icon(Icons.mail_outlined),
                                    onsave: (email) {
                                      _formData['cemail'] = email ?? "";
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
                                    hintText: "Enter gaurdian E-mail",
                                    textInputAction: TextInputAction.next,
                                    keyboardtype: TextInputType.emailAddress,
                                    prefix: Icon(Icons.contact_mail_outlined),
                                    onsave: (gemail) {
                                      _formData['gemail'] =
                                          gemail?.trim().toLowerCase() ?? "";
                                    },
                                    validate: (gemail) {
                                      if (gemail!.isEmpty ||
                                          gemail.length < 3 ||
                                          !gemail.contains("@")) {
                                        return 'Enter Correct E-mail';
                                      }
                                      return null;
                                    },
                                  ),
                                  CustomTextfield(
                                    hintText: "Enter Password",
                                    isPassword: isPasswordShown, // Obscure text when isPasswordShown is false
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
                                  CustomTextfield(
                                    hintText: "reType Password",
                                    isPassword: isretypePasswordShown, // Obscure text when isPasswordShown is false
                                    prefix: Icon(Icons.vpn_key_rounded),
                                    onsave: (password) {
                                      _formData['rpassword'] = password ?? "";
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
                                          isretypePasswordShown =
                                              !isretypePasswordShown;
                                        });
                                      },
                                      icon: isretypePasswordShown
                                          ? Icon(Icons.visibility)
                                          : Icon(Icons.visibility_off),
                                    ),
                                  ),
                                  PrimaryButton(
                                    title: 'REGISTER',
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

                          // Register New User
                          Secondarybutton(
                            title: 'Login with your account',
                            onPressed: () {
                              goTo(context, LoginScreen());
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
