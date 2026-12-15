import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:women_safety_app/services/location_service.dart';
import 'package:women_safety_app/utils/nearby_places_map_links.dart';
import 'package:women_safety_app/widgets/home_widgets/live_safe/BusStopCard.dart';
import 'package:women_safety_app/widgets/home_widgets/live_safe/HospitalCard.dart';
import 'package:women_safety_app/widgets/home_widgets/live_safe/PharmacyCard.dart';
import 'package:women_safety_app/widgets/home_widgets/live_safe/PoliceStationCard.dart';

class LiveSafe extends StatelessWidget {
  const LiveSafe({super.key});

  static Future<void> openMap(BuildContext context, String searchTerm) async {
    try {
      final LocationSnapshot location = await LocationService()
          .getCurrentLocation();
      final bool isAndroid =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
      if (isAndroid) {
        final bool launched = await launchUrl(
          NearbyPlacesMapLinks.android(location, searchTerm),
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          return;
        }
      }

      final bool launched = await launchUrl(
        NearbyPlacesMapLinks.web(location, searchTerm),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw StateError('No app could open the nearby places map.');
      }

      if (location.isCached && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Using your last available location.')),
        );
      }
    } on LocationAccessException catch (error) {
      if (!context.mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Location unavailable'),
          content: Text(error.message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                final bool opened = await error.openSettings();
                if (!opened && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Could not open location settings.'),
                    ),
                  );
                }
              },
              child: const Text('Open settings'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open nearby places: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      width: MediaQuery.of(context).size.width,
      child: ListView(
        physics: BouncingScrollPhysics(),
        scrollDirection: Axis.horizontal,
        children: [
          PoliceStationCard(
            onMapFunction: (searchTerm) => openMap(context, searchTerm),
          ),
          BusStopCard(
            onMapFunction: (searchTerm) => openMap(context, searchTerm),
          ),
          HospitalCard(
            onMapFunction: (searchTerm) => openMap(context, searchTerm),
          ),
          Pharmacycard(
            onMapFunction: (searchTerm) => openMap(context, searchTerm),
          ),
        ],
      ),
    );
  }
}
