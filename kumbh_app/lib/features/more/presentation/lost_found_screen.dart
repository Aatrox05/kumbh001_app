import 'dart:convert';
// Removed dart:io import for web compatibility

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:kumbh_app/app/providers.dart';
import 'package:kumbh_app/l10n/app_localizations.dart';
import '../data/lost_found_report_model.dart';

class LostFoundScreen extends ConsumerStatefulWidget {
  const LostFoundScreen({super.key});

  @override
  ConsumerState<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends ConsumerState<LostFoundScreen> {
  int tabIndex = 0;
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final ageController = TextEditingController();
  String gender = 'select';
  final locationController = TextEditingController();
  final contactController = TextEditingController();
  final descController = TextEditingController();

  XFile? _pickedImage;
  bool _uploading = false;

  @override
  void dispose() {
    nameController.dispose();
    ageController.dispose();
    locationController.dispose();
    contactController.dispose();
    descController.dispose();
    super.dispose();
  }

  void _clearForm() {
    nameController.clear();
    ageController.clear();
    locationController.clear();
    contactController.clear();
    descController.clear();
    setState(() {
      gender = 'select';
      _pickedImage = null;
      _uploading = false;
    });
  }

  Future<void> _showImagePickerOptions() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        final l10n = AppLocalizations.of(context)!;
        return SafeArea(
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.uploadPhoto,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6E9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text('📷', style: TextStyle(fontSize: 24)),
                    ),
                  ),
                  title: Text(
                    l10n.takePhoto,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.openCamera),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await _pickImage(ImageSource.camera);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF6E9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text('🖼', style: TextStyle(fontSize: 24)),
                    ),
                  ),
                  title: Text(
                    l10n.chooseFromGallery,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(l10n.selectFromGallery),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await _pickImage(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (image == null) return;

      final int fileSize = await image.length();
      const int maxSize = 10 * 1024 * 1024;

      if (fileSize > maxSize) {
        if (mounted) {
          final l10n = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.imageTooLarge),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      setState(() {
        _pickedImage = image;
      });
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.permissionRequired),
          ),
        );
      }
    }
  }

  Future<void> _replaceImage() async {
    await _showImagePickerOptions();
  }

  void _deleteImage() {
    setState(() {
      _pickedImage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reports = ref.watch(lostFoundNotifierProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF6E9),
      appBar: AppBar(
        title: Text(l10n.lostAndFound),
        backgroundColor: const Color(0xFFFF7A00),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 100),
          children: [
            const SizedBox(height: 12),
            _SegmentedTabs(
              index: tabIndex,
              onChanged: (i) => setState(() => tabIndex = i),
            ),
            const SizedBox(height: 16),
            _ReportCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tabIndex == 0 ? l10n.reportLostPerson : l10n.reportFoundPerson,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        _TextField(controller: nameController, label: l10n.fullName, hint: l10n.enterFullName),
                        Row(
                          children: [
                            Expanded(
                              child: _TextField(
                                controller: ageController,
                                label: l10n.age,
                                hint: l10n.age,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _Dropdown(
                                label: l10n.gender,
                                value: gender,
                                items: const ['select', 'Male', 'Female', 'Other'],
                                itemLabels: {
                                  'select': l10n.genderSelect,
                                  'Male': l10n.genderMale,
                                  'Female': l10n.genderFemale,
                                  'Other': l10n.genderOther,
                                },
                                onChanged: (v) => setState(() => gender = v ?? 'select'),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _TextField(
                                controller: locationController,
                                label: l10n.lastSeenLocation,
                                hint: l10n.lastSeenLocation,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _TextField(
                                controller: contactController,
                                label: l10n.contactNumber,
                                hint: l10n.enterContact,
                                keyboardType: TextInputType.phone,
                              ),
                            ),
                          ],
                        ),
                        _TextField(
                          controller: descController,
                          label: l10n.description,
                          hint: l10n.enterPersonDetails,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 8),
                        _UploadRow(
                          pickedImage: _pickedImage,
                          uploading: _uploading,
                          onPick: _showImagePickerOptions,
                          onReplace: _replaceImage,
                          onDelete: _deleteImage,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 48,
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF5722),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 4,
                            ),
                            onPressed: () async {
                              final name = nameController.text.trim();
                              final ageText = ageController.text.trim();
                              final loc = locationController.text.trim();
                              final contact = contactController.text.trim();
                              final desc = descController.text.trim();

                              final messenger = ScaffoldMessenger.of(context);
                              if (name.isEmpty || ageText.isEmpty || contact.isEmpty) {
                                messenger.showSnackBar(
                                  SnackBar(content: Text(l10n.fillRequiredFields)),
                                );
                                return;
                              }

                              String? imageBase64;
                              if (_pickedImage != null) {
                                setState(() {
                                  _uploading = true;
                                });
                                try {
                                  final bytes = await _pickedImage!.readAsBytes();
                                  imageBase64 = base64.encode(bytes);
                                } catch (e) {
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(l10n.failedToProcessImage)),
                                  );
                                } finally {
                                  if (mounted) {
                                    setState(() {
                                      _uploading = false;
                                    });
                                  }
                                }
                              }

                              final report = LostFoundReport(
                                name: name,
                                age: int.tryParse(ageText) ?? 0,
                                gender: gender,
                                location: loc,
                                contact: contact,
                                description: desc,
                                isLost: tabIndex == 0,
                                imageBase64: imageBase64,
                              );

                              final result = await ref
                                  .read(lostFoundNotifierProvider.notifier)
                                  .addReport(report);
                              if (!mounted) return;
                              _clearForm();

                              final isOnline = result['isOnline'] == true;
                              final serverStatus = result['status'] as String?;

                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isOnline && serverStatus == 'PENDING_REVIEW'
                                        ? l10n.reportSubmittedCloud
                                        : l10n.reportSavedDevice,
                                  ),
                                  backgroundColor: isOnline
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFFD97706),
                                  duration: const Duration(seconds: 4),
                                ),
                              );
                            },
                            child: _uploading
                                ? Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        l10n.processing,
                                        style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                                      ),
                                    ],
                                  )
                                : Text(
                                    l10n.submitReport,
                                    style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (reports.isNotEmpty) ...[
              Text(
                l10n.mySubmissions,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: reports.length,
                itemBuilder: (context, index) {
                  final r = reports[index];
                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: r.imageBase64 != null && r.imageBase64!.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                width: 48,
                                height: 48,
                                color: const Color(0xFFFFF6E9),
                                child: const Icon(
                                  Icons.image,
                                  color: Color(0xFFFF7A00),
                                  size: 24,
                                ),
                              ),
                            )
                          : null,
                      title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${r.isLost ? "Lost" : "Found/Safe"} · ${r.location}'),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: r.status == 'APPROVED'
                                      ? const Color(0xFFDCFCE7)
                                      : r.status == 'PENDING_REVIEW'
                                          ? const Color(0xFFFEF3C7)
                                          : r.status == 'RESOLVED'
                                              ? const Color(0xFFE0F2FE)
                                              : const Color(0xFFFFEDD5),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  r.status == 'APPROVED'
                                      ? l10n.statusApproved
                                      : r.status == 'PENDING_REVIEW'
                                          ? l10n.statusPendingReview
                                          : r.status == 'RESOLVED'
                                              ? l10n.statusResolved
                                              : l10n.statusWaitingUpload,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: r.status == 'APPROVED'
                                        ? const Color(0xFF15803D)
                                        : r.status == 'PENDING_REVIEW'
                                            ? const Color(0xFFB45309)
                                            : r.status == 'RESOLVED'
                                                ? const Color(0xFF0369A1)
                                                : const Color(0xFFC2410C),
                                  ),
                                ),
                              ),
                              if (r.serverId != null) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '#${r.serverId}',
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      trailing: Icon(
                        r.synced ? Icons.cloud_done : Icons.cloud_upload_outlined,
                        color: r.synced ? Colors.green : Colors.orange,
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UploadRow extends StatelessWidget {
  final XFile? pickedImage;
  final bool uploading;
  final VoidCallback onPick;
  final VoidCallback onReplace;
  final VoidCallback onDelete;

  const _UploadRow({
    required this.pickedImage,
    required this.uploading,
    required this.onPick,
    required this.onReplace,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (pickedImage != null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
                // Platform‑agnostic preview for web & mobile
                child: FutureBuilder<Uint8List>(
                  future: pickedImage!.readAsBytes(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const SizedBox(
                        width: 120,
                        height: 120,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        snapshot.data!,
                        width: 120,
                        height: 120,
                        fit: BoxFit.cover,
                      ),
                    );
                  },
                ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  l10n.photoSelected,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  pickedImage!.name,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: uploading ? null : onReplace,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFF7A00)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        icon: const Icon(
                          Icons.refresh,
                          size: 18,
                          color: Color(0xFFFF7A00),
                        ),
                        label: Text(
                          l10n.replace,
                          style: const TextStyle(
                            color: Color(0xFFFF7A00),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: uploading ? null : onDelete,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: Colors.red,
                        ),
                        label: Text(
                          l10n.deleteLabel,
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    return InkWell(
      onTap: uploading ? null : onPick,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFFFF7A00),
            style: BorderStyle.solid,
          ),
          color: const Color(0xFFFF7A00).withValues(alpha: 0.04),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.upload, color: Color(0xFFFF7A00)),
            const SizedBox(width: 8),
            Text(
              uploading ? l10n.processingImage : l10n.uploadPhoto,
              style: const TextStyle(
                color: Color(0xFFFF7A00),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentedTabs extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const _SegmentedTabs({required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => onChanged(0),
              borderRadius: BorderRadius.circular(24),
              child: Container(
                decoration: BoxDecoration(
                  color: index == 0 ? const Color(0xFFFF7A00).withValues(alpha: 0.08) : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Text(
                    l10n.reportLostTab,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: index == 0 ? const Color(0xFFFF7A00) : Colors.black54,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => onChanged(1),
              borderRadius: BorderRadius.circular(24),
              child: Container(
                decoration: BoxDecoration(
                  color: index == 1 ? const Color(0xFFFF7A00).withValues(alpha: 0.08) : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Text(
                    l10n.safeFoundTab,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: index == 1 ? const Color(0xFFFF7A00) : Colors.black54,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final Widget child;
  const _ReportCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
        border: Border.all(color: Colors.black12),
      ),
      child: child,
    );
  }
}

class _TextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final int maxLines;
  const _TextField({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: const Color(0xFFF9F9F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.black26),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.black26),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final Map<String, String> itemLabels;
  final ValueChanged<String?> onChanged;
  const _Dropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabels,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F9F9),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.black26),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              items: items
                  .map((e) => DropdownMenuItem<String>(
                        value: e,
                        child: Text(itemLabels[e] ?? e),
                      ))
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
