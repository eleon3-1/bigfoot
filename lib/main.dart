import 'package:flutter/material.dart';

import 'sign_in_screen.dart';

void main() {
  runApp(
    MaterialApp(
      title: 'Bigfoot',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blueGrey),
      home: const SignInScreen(),
    ),
  );
}
