import 'package:flutter/material.dart';

/// Custom Illustrations for the 6 Home Screen Shortcut Cards:
/// 1. Place to visit
/// 2. Events
/// 3. Maps
/// 4. SOS
/// 5. Lost & Found
/// 6. Best Delicacies

class PlaceToVisitIllustration extends StatelessWidget {
  final double size;
  const PlaceToVisitIllustration({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/icons/home/Place_to_visit.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

class EventsIllustration extends StatelessWidget {
  final double size;
  const EventsIllustration({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/icons/home/Events.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

class MapsIllustration extends StatelessWidget {
  final double size;
  const MapsIllustration({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/icons/home/Map.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

class SosIllustration extends StatelessWidget {
  final double size;
  const SosIllustration({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/icons/home/SOS (2).png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

class LostFoundIllustration extends StatelessWidget {
  final double size;
  const LostFoundIllustration({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/icons/home/Lost_found.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

class DelicaciesIllustration extends StatelessWidget {
  final double size;
  const DelicaciesIllustration({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/icons/home/delicacies.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}
