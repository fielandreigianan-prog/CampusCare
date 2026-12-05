import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/email_message.dart';
import 'firestore_service.dart';

class EmailService {
  static final EmailService _instance = EmailService._internal();
  factory EmailService() => _instance;
  EmailService._internal();

  static const String _emailsStorageKey = 'campuscare_inbox_emails_v1';

  final ValueNotifier<List<EmailMessage>> emailsNotifier = ValueNotifier<List<EmailMessage>>([]);

  static List<EmailMessage> get _defaultSeedEmails => [];

  /// Loads emails from persistent SharedPreferences storage or seeds default emails
  Future<List<EmailMessage>> fetchEmails({
    bool forceRefresh = false,
    bool simulateError = false,
  }) async {
    // Artificial small delay for network realism
    await Future.delayed(const Duration(milliseconds: 400));

    if (simulateError) {
      throw Exception('Failed to connect to CatSU Email Exchange server. Please check your network.');
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final storedJson = prefs.getString(_emailsStorageKey);

      List<EmailMessage> list = [];
      if (storedJson != null && storedJson.trim().isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(storedJson);
        list = decoded.map((item) => EmailMessage.fromJson(item as Map<String, dynamic>)).toList();
      }

      // If empty or never seeded, seed default realistic emails
      if (list.isEmpty) {
        list = List.from(_defaultSeedEmails);
        await _persistEmails(list);
      }

      // Sync seed emails with Cloud Firestore
      FirestoreService().syncSeedEmails(_defaultSeedEmails);

      // Sort with newest emails at the top
      list.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));

      emailsNotifier.value = List.unmodifiable(list);
      return list;
    } catch (e) {
      if (simulateError) rethrow;
      // Fallback in case of json decoding issue
      final fallback = List<EmailMessage>.from(_defaultSeedEmails);
      emailsNotifier.value = List.unmodifiable(fallback);
      return fallback;
    }
  }

  /// Ingests a new incoming email, extracts sender name with fallback,
  /// prepends it to the inbox list, and persists to storage.
  Future<EmailMessage> receiveNewEmail({
    required String from,
    required String subject,
    required String body,
    String? category,
  }) async {
    final newId = 'em-${DateTime.now().millisecondsSinceEpoch}';
    final email = EmailMessage.create(
      id: newId,
      from: from,
      subject: subject,
      body: body,
      receivedAt: DateTime.now(),
      isRead: false,
      category: category ?? 'Work Order',
    );

    final currentList = List<EmailMessage>.from(emailsNotifier.value);
    currentList.insert(0, email);

    emailsNotifier.value = List.unmodifiable(currentList);
    await _persistEmails(currentList);

    // Sync to Cloud Firestore
    FirestoreService().saveEmail(email);

    return email;
  }

  /// Marks an individual email as read
  Future<void> markAsRead(String emailId) async {
    final currentList = List<EmailMessage>.from(emailsNotifier.value);
    final idx = currentList.indexWhere((e) => e.id == emailId);
    if (idx != -1) {
      currentList[idx] = currentList[idx].copyWith(isRead: true);
      emailsNotifier.value = List.unmodifiable(currentList);
      await _persistEmails(currentList);
    }
  }

  /// Marks all emails as read
  Future<void> markAllAsRead() async {
    final updated = emailsNotifier.value.map((e) => e.copyWith(isRead: true)).toList();
    emailsNotifier.value = List.unmodifiable(updated);
    await _persistEmails(updated);
  }

  /// Deletes an email from the inbox
  Future<void> deleteEmail(String emailId) async {
    final currentList = List<EmailMessage>.from(emailsNotifier.value);
    currentList.removeWhere((e) => e.id == emailId);
    emailsNotifier.value = List.unmodifiable(currentList);
    await _persistEmails(currentList);
  }

  /// Helper to persist emails list into SharedPreferences
  Future<void> _persistEmails(List<EmailMessage> list) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(list.map((e) => e.toJson()).toList());
    await prefs.setString(_emailsStorageKey, jsonStr);
  }

  /// Resets inbox to initial default state (useful for test resets)
  Future<void> resetInbox() async {
    final fresh = List<EmailMessage>.from(_defaultSeedEmails);
    emailsNotifier.value = List.unmodifiable(fresh);
    await _persistEmails(fresh);
  }

  /// Clears all emails to test the empty state
  Future<void> clearAllEmails() async {
    emailsNotifier.value = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emailsStorageKey);
  }
}
