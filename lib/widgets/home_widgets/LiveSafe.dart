import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:women_safety_app/widgets/home_widgets/live_safe/BusStopCard.dart';
import 'package:women_safety_app/widgets/home_widgets/live_safe/HospitalCard.dart';
import 'package:women_safety_app/widgets/home_widgets/live_safe/PharmacyCard.dart';
import 'package:women_safety_app/widgets/home_widgets/live_safe/PoliceStationCard.dart';

class LiveSafe extends StatelessWidget {
  const LiveSafe({super.key});

  static Future<void> openMap(String location) async {
    String googleUrl = 'https://www.google.com/maps/search/$location';
    final Uri _url = Uri.parse(googleUrl);
    try {
      await launchUrl(_url);
    } catch (e) {
      Fluttertoast.showToast(
        msg: 'Something went Wrong! Call Emergency number',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 500,
      width: MediaQuery.of(context).size.width,
      child: ListView(
        physics: BouncingScrollPhysics(),
        scrollDirection: Axis.horizontal,
        children: [
          PoliceStationCard(onMapFunction: openMap),
          BusStopCard(onMapFunction: openMap),
          HospitalCard(onMapFunction: openMap),
          Pharmacycard(onMapFunction: openMap),
        ],
      ),
    );
  }
}
