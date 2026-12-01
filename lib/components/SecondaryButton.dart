import 'package:flutter/material.dart';
import 'package:women_safety_app/utils/contants.dart';

class Secondarybutton extends StatelessWidget {
  final String title;
  final Function onPressed;
  const Secondarybutton({
    Key? key,
    required this.title,
    required this.onPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      child: TextButton(
        onPressed: () {
          onPressed();
        },
        child: Text(
          title,
          style: TextStyle(
            fontSize: 20,
            color: Color.fromARGB(255, 50, 87, 190),
          )
        ),
      ),
    );
  }
}
