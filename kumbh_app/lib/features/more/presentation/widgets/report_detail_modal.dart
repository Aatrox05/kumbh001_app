import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/public_lost_report.dart';

/// Verified emergency contact numbers and labels for the Lost & Found help panel.
///
/// IMPORTANT — Do NOT hardcode helpline numbers directly in UI widgets.
/// All contact information displayed to visitors must come from this configuration
/// object so labels and numbers can be updated without rebuilding the app.
///
/// Verified sources used:
///   - Emergency services: 112  (national standard)
///   - Police: 100              (Nashik police; source: nashik.gov.in listings)
///   - NTKMA office: 0253-2461909 (Nashik-Trimbak Kumbh Mela Authority official contact)
///
/// The number "1924" appeared in earlier data as a Sadhugram helpdesk line but
/// has NOT been independently confirmed as an active, authoritative Kumbh Mela
/// Lost & Found control room number for the 2027 event. It has been removed
/// until an official NTKMA/government source can confirm the correct number.
class LostFoundContact {
  final String label;
  final String number;
  final IconData icon;
  final bool isPrimary;

  const LostFoundContact({
    required this.label,
    required this.number,
    required this.icon,
    this.isPrimary = false,
  });
}

class LostFoundContacts {
  LostFoundContacts._();

  static List<LostFoundContact> verified = [
    const LostFoundContact(
      label: 'Police (100)',
      number: '100',
      icon: Icons.local_police,
      isPrimary: true,
    ),
    const LostFoundContact(
      label: 'Emergency (112)',
      number: '112',
      icon: Icons.phone,
      isPrimary: false,
    ),
    const LostFoundContact(
      label: 'NTKMA Office',
      number: '02532461909',
      icon: Icons.account_balance,
      isPrimary: false,
    ),
  ];
}

class FullScreenImageViewer extends StatelessWidget {
  final String imageUrl;
  final String title;

  const FullScreenImageViewer({
    super.key,
    required this.imageUrl,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 5.0,
          clipBehavior: Clip.none,
          child: ReportImageWidget(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      ),
    );
  }
}

class ReportImageWidget extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;

  const ReportImageWidget({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.contain,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.trim().isEmpty) {
      return _buildFallback();
    }

    final trimmed = imageUrl!.trim();

    // 1. Network image
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Image.network(
        trimmed,
        width: width,
        height: height,
        fit: fit,
        alignment: Alignment.center,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            width: width,
            height: height,
            child: const Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEA580C)),
                ),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => _buildFallback(),
      );
    }

    // 2. Base64 data URI or raw base64 string
    try {
      String base64Str = trimmed;
      if (base64Str.contains(',')) {
        base64Str = base64Str.split(',')[1];
      }
      final Uint8List bytes = base64Decode(base64Str);
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        alignment: Alignment.center,
        errorBuilder: (context, error, stackTrace) => _buildFallback(),
      );
    } catch (_) {
      return _buildFallback();
    }
  }

  Widget _buildFallback() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFF5F5F4),
      child: const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: Color(0xFFA8A29E),
          size: 40,
        ),
      ),
    );
  }
}

class ReportDetailModal extends StatelessWidget {
  final PublicLostReport report;

  const ReportDetailModal({super.key, required this.report});

  static void show(BuildContext context, PublicLostReport report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ReportDetailModal(report: report),
    );
  }

  Color _badgeBgColor() {
    final norm = report.reportType.toUpperCase().replaceAll(' ', '_');
    if (norm.contains('MISSING')) return const Color(0xFFFFEDD5);
    if (norm.contains('FOUND_PERSON')) return const Color(0xFFDCFCE7);
    if (norm.contains('FOUND_ITEM')) return const Color(0xFFE0F2FE);
    return const Color(0xFFF3E8FF);
  }

  Color _badgeTextColor() {
    final norm = report.reportType.toUpperCase().replaceAll(' ', '_');
    if (norm.contains('MISSING')) return const Color(0xFFC2410C);
    if (norm.contains('FOUND_PERSON')) return const Color(0xFF15803D);
    if (norm.contains('FOUND_ITEM')) return const Color(0xFF0369A1);
    return const Color(0xFF6B21A8);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final hasImage = report.imageUrl != null && report.imageUrl!.trim().isNotEmpty;

    return Container(
      constraints: BoxConstraints(
        maxHeight: size.height * 0.90,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Full Uncropped Photograph Area
                  if (hasImage) ...[
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FullScreenImageViewer(
                              imageUrl: report.imageUrl!,
                              title: report.displayTitle,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        width: double.infinity,
                        constraints: BoxConstraints(
                          maxHeight: (size.height * 0.38).clamp(200.0, 320.0),
                          minHeight: 180,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F4), // Neutral background for unused aspect ratio space
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE7E5E4)),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Full image centered with BoxFit.contain (Preserves entire head, face, aspect ratio)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: ReportImageWidget(
                                imageUrl: report.imageUrl,
                                fit: BoxFit.contain,
                                width: double.infinity,
                              ),
                            ),

                            // Zoom / Pan tap indicator pill
                            Positioned(
                              bottom: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.zoom_in, color: Colors.white, size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      'Tap to expand',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    _buildFallbackImage(),
                    const SizedBox(height: 16),
                  ],

                  // Badge & Verification Status Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _badgeBgColor(),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          report.categoryBadge,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _badgeTextColor(),
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (report.isVerified) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.verified, size: 14, color: Color(0xFF16A34A)),
                              SizedBox(width: 4),
                              Text(
                                'Verified Report',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF16A34A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule, size: 14, color: Color(0xFFD97706)),
                              SizedBox(width: 4),
                              Text(
                                'Pending Review',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFD97706),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Report Title
                  Text(
                    report.displayTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1C1917),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Metadata Cards Container
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBF5),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFFEDD5)),
                    ),
                    child: Column(
                      children: [
                        // Location row with distinct label depending on report type
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on_outlined, size: 18, color: Color(0xFFEA580C)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: const TextStyle(fontSize: 13, color: Color(0xFF44403C)),
                                  children: [
                                    TextSpan(
                                      text: '${report.locationLabel}: ',
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                    TextSpan(
                                      text: report.lastSeenLocation,
                                      style: const TextStyle(fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const Divider(height: 18, color: Color(0xFFFFEDD5)),

                        // Date and Time row using actual backend submission timestamp
                        Row(
                          children: [
                            const Icon(Icons.access_time, size: 18, color: Color(0xFFEA580C)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: const TextStyle(fontSize: 13, color: Color(0xFF44403C)),
                                  children: [
                                    const TextSpan(
                                      text: 'Reported: ',
                                      style: TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                    TextSpan(
                                      text: report.formattedReportedTime,
                                      style: const TextStyle(color: Color(0xFF78716C)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Person-specific metadata: Age and Gender (Only rendered for persons, NEVER for items)
                        if (report.isPerson) ...[
                          if (report.age != null && report.age! > 0) ...[
                            const Divider(height: 18, color: Color(0xFFFFEDD5)),
                            Row(
                              children: [
                                const Icon(Icons.cake_outlined, size: 18, color: Color(0xFFEA580C)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: const TextStyle(fontSize: 13, color: Color(0xFF44403C)),
                                      children: [
                                        const TextSpan(
                                          text: 'Age: ',
                                          style: TextStyle(fontWeight: FontWeight.w700),
                                        ),
                                        TextSpan(
                                          text: '${report.age} years old',
                                          style: const TextStyle(color: Color(0xFF78716C)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],

                          if (report.gender != null &&
                              report.gender!.isNotEmpty &&
                              report.gender!.toLowerCase() != 'select') ...[
                            const Divider(height: 18, color: Color(0xFFFFEDD5)),
                            Row(
                              children: [
                                const Icon(Icons.person_outline, size: 18, color: Color(0xFFEA580C)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: const TextStyle(fontSize: 13, color: Color(0xFF44403C)),
                                      children: [
                                        const TextSpan(
                                          text: 'Gender: ',
                                          style: TextStyle(fontWeight: FontWeight.w700),
                                        ),
                                        TextSpan(
                                          text: report.gender!,
                                          style: const TextStyle(color: Color(0xFF78716C)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Full Description (Uncut, complete text wrapping)
                  if (report.description.isNotEmpty) ...[
                    const Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1C1917),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAF9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFE7E5E4)),
                      ),
                      child: Text(
                        report.description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF44403C),
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Official Helpline & Police Assistance Actions
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFFD7B2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.info_outline, size: 20, color: Color(0xFFEA580C)),
                            const SizedBox(width: 8),
                            Text(
                              report.isPerson
                                  ? 'Have you seen this person?'
                                  : 'Have you found or seen this item?',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF9A3412),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          report.isPerson
                              ? 'Please immediately notify the Kumbh Mela Lost & Found Control Center or visit any nearby Police Assistance Desk.'
                              : 'Please deposit found items or report sightings to the nearest Sadhugram or Ghat Police Helpdesk.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF7C2D12),
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            ...LostFoundContacts.verified.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final contact = entry.value;
                              final isFirst = idx == 0;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(left: isFirst ? 0 : 10),
                                  child: contact.isPrimary
                                      ? ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFFEA580C),
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                          ),
                                          icon: Icon(contact.icon, size: 18),
                                          label: Text(
                                            contact.label,
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                          ),
                                          onPressed: () async {
                                            final uri = Uri.parse('tel:${contact.number}');
                                            if (await canLaunchUrl(uri)) {
                                              await launchUrl(uri);
                                            }
                                          },
                                        )
                                      : OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: const Color(0xFFEA580C),
                                            side: const BorderSide(color: Color(0xFFEA580C)),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                          ),
                                          icon: Icon(contact.icon, size: 18),
                                          label: Text(
                                            contact.label,
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                          ),
                                          onPressed: () async {
                                            final uri = Uri.parse('tel:${contact.number}');
                                            if (await canLaunchUrl(uri)) {
                                              await launchUrl(uri);
                                            }
                                          },
                                        ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackImage() {
    return Container(
      width: double.infinity,
      height: 150,
      decoration: BoxDecoration(
        color: const Color(0xFFFDE68A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              report.isPerson ? Icons.face : Icons.inventory_2_outlined,
              size: 50,
              color: const Color(0xFFD97706),
            ),
            const SizedBox(height: 6),
            Text(
              report.categoryBadge,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF92400E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
