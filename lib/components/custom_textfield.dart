import 'package:flutter/material.dart';
import 'package:women_safety_app/utils/contants.dart';

class CustomTextfield extends StatelessWidget {
  final String? hintText;
  final TextEditingController? controller;
  final String? Function(String?)? validate;
  final String? Function(String?)? onsave;
  final int? maxLines;
  final bool isPassword;
  final bool enable;
  final bool? check;
  final TextInputType? keyboardtype;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final Widget? prefix;
  final Widget? suffix;

  CustomTextfield({
    this.controller,
    this.enable=true,
    this.focusNode,
    this.hintText,
    this.isPassword=false,
    this.check,
    this.keyboardtype,
    this.maxLines,
    this.onsave,
    this.prefix,
    this.suffix,
    this.textInputAction,
    this.validate,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      enabled: enable==true?true:enable,
      maxLines: maxLines==null?1:maxLines,
      onSaved: onsave,
      focusNode: focusNode,
      textInputAction: textInputAction,
      keyboardType: keyboardtype==null?TextInputType.name:keyboardtype,
      controller: controller,
      validator: validate,
      obscureText: isPassword==false?false:isPassword,
      decoration: InputDecoration(
        prefixIcon: prefix,
        suffixIcon: suffix,
        labelText: hintText?? "hint text..",
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(
            style: BorderStyle.solid, 
            color: Color.fromARGB(255, 213, 81, 125),
          ),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(
            style: BorderStyle.solid,
            color: primaryColor,
          ),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(
            style: BorderStyle.solid,
            color: Color.fromARGB(255, 213, 81, 125),
          ),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(
            style: BorderStyle.solid, 
            color: primaryColor
          ),
        ),
      ),
    );
  }
}
