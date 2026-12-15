import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LocationIssue {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
}

class LocationAccessException implements Exception {
  const LocationAccessException(this.issue, {this.cause});

  final LocationIssue issue;
  final Object? cause;

  String get message => switch (issue) {
    LocationIssue.serviceDisabled => 'Location services are turned off.',
    LocationIssue.permissionDenied =>
      'Location permission is needed to search nearby places.',
    LocationIssue.permissionDeniedForever =>
      'Location permission is blocked. Enable it in app settings.',
    LocationIssue.unavailable =>
      'A current or cached location could not be obtained.',
  };

  Future<bool> openSettings() => switch (issue) {
    LocationIssue.serviceDisabled ||
    LocationIssue.unavailable => Geolocator.openLocationSettings(),
    LocationIssue.permissionDenied ||
    LocationIssue.permissionDeniedForever => Geolocator.openAppSettings(),
  };

  @override
  String toString() => cause == null ? message : '$message ($cause)';
}

class LocationSnapshot {
  const LocationSnapshot({
    required this.latitude,
    required this.longitude,
    required this.speedMetersPerSecond,
    required this.headingDegrees,
    required this.timestamp,
    required this.isCached,
  });

  final double latitude;
  final double longitude;
  final double speedMetersPerSecond;
  final double headingDegrees;
  final DateTime timestamp;
  final bool isCached;

  double get speedKmh => speedMetersPerSecond * 3.6;
}

class LocationService {
  static const _latitudeKey = 'last_location_latitude';
  static const _longitudeKey = 'last_location_longitude';
  static const _speedKey = 'last_location_speed';
  static const _headingKey = 'last_location_heading';
  static const _timestampKey = 'last_location_timestamp';

  Future<LocationSnapshot> getCurrentLocation() async {
    final bool serviceEnabled;
    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
    } catch (error) {
      throw LocationAccessException(LocationIssue.unavailable, cause: error);
    }

    if (!serviceEnabled) {
      throw const LocationAccessException(LocationIssue.serviceDisabled);
    }

    LocationPermission permission;
    try {
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
    } catch (error) {
      throw LocationAccessException(LocationIssue.unavailable, cause: error);
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationAccessException(
        LocationIssue.permissionDeniedForever,
      );
    }
    if (permission == LocationPermission.denied) {
      throw const LocationAccessException(LocationIssue.permissionDenied);
    }

    try {
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      final snapshot = _fromPosition(position, isCached: false);
      await _save(snapshot);
      return snapshot;
    } catch (error) {
      final LocationSnapshot? lastKnown = await _getLastKnownLocation();
      if (lastKnown != null) {
        await _save(lastKnown);
        return lastKnown;
      }

      final LocationSnapshot? cached = await _getCachedLocation();
      if (cached != null) {
        return cached;
      }

      throw LocationAccessException(LocationIssue.unavailable, cause: error);
    }
  }

  LocationSnapshot _fromPosition(Position position, {required bool isCached}) {
    return LocationSnapshot(
      latitude: position.latitude,
      longitude: position.longitude,
      speedMetersPerSecond: position.speed.isFinite ? position.speed : 0,
      headingDegrees: position.heading.isFinite ? position.heading : 0,
      timestamp: position.timestamp,
      isCached: isCached,
    );
  }

  Future<LocationSnapshot?> _getLastKnownLocation() async {
    try {
      final Position? position = await Geolocator.getLastKnownPosition();
      return position == null ? null : _fromPosition(position, isCached: true);
    } catch (error) {
      debugPrint('Could not read the last known location: $error');
      return null;
    }
  }

  Future<void> _save(LocationSnapshot location) async {
    try {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      await preferences.setDouble(_latitudeKey, location.latitude);
      await preferences.setDouble(_longitudeKey, location.longitude);
      await preferences.setDouble(_speedKey, location.speedMetersPerSecond);
      await preferences.setDouble(_headingKey, location.headingDegrees);
      await preferences.setInt(
        _timestampKey,
        location.timestamp.millisecondsSinceEpoch,
      );
    } catch (error) {
      debugPrint('Could not cache the latest location: $error');
    }
  }

  Future<LocationSnapshot?> _getCachedLocation() async {
    try {
      final SharedPreferences preferences =
          await SharedPreferences.getInstance();
      final double? latitude = preferences.getDouble(_latitudeKey);
      final double? longitude = preferences.getDouble(_longitudeKey);
      if (latitude == null ||
          longitude == null ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        return null;
      }

      return LocationSnapshot(
        latitude: latitude,
        longitude: longitude,
        speedMetersPerSecond: preferences.getDouble(_speedKey) ?? 0,
        headingDegrees: preferences.getDouble(_headingKey) ?? 0,
        timestamp: DateTime.fromMillisecondsSinceEpoch(
          preferences.getInt(_timestampKey) ?? 0,
        ),
        isCached: true,
      );
    } catch (error) {
      debugPrint('Could not read the cached location: $error');
      return null;
    }
  }
}
