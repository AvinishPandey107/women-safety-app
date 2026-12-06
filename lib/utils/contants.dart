import 'package:flutter/material.dart';

Color primaryColor = Color.fromARGB(255, 203, 160, 172);
Color primaryColor1 = Color.fromARGB(255, 213, 81, 125);


void goTo(BuildContext context, Widget nextScreen){
  Navigator.push(
    context,
    MaterialPageRoute(
    builder: (context) => nextScreen,
    ),
  );
}

progressIndicator(BuildContext context){
  showDialog(
      barrierDismissible: false,
      context: context, builder: (context) => Center(child: CircularProgressIndicator(
        backgroundColor: primaryColor,
        strokeWidth: 4,
      )));
}

dialogueBox(BuildContext context, String text){
  showDialog(
        context: context, 
        builder: (context) => AlertDialog(
          title: Text(text),
        )
      );
}