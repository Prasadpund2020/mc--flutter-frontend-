import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PickedContact {
  const PickedContact({required this.name, required this.phoneDigits});

  final String name;
  final String phoneDigits;
}

/// Imports a contact's name & phone number using the native device picker.
class ContactPickerService {
  const ContactPickerService();

  Future<PickedContact?> pickContact() async {
    if (kIsWeb) return null;
    final status =
        await FlutterContacts.permissions.request(PermissionType.read);
    final granted = status == PermissionStatus.granted ||
        status == PermissionStatus.limited;
    if (!granted) return null;

    final contact = await FlutterContacts.native.showPicker(
      properties: {ContactProperty.name, ContactProperty.phone},
    );
    if (contact == null) return null;

    final rawPhone = contact.phones.isNotEmpty ? contact.phones.first.number : '';
    var digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10 && digits.startsWith('91')) {
      digits = digits.substring(digits.length - 10);
    }

    return PickedContact(
      name: contact.displayName ?? '',
      phoneDigits: digits,
    );
  }
}

final contactPickerServiceProvider = Provider<ContactPickerService>(
  (ref) => const ContactPickerService(),
);
