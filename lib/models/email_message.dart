class EmailMessage {
  final String id;
  final String from;
  final String senderName;
  final String senderEmail;
  final String subject;
  final String preview;
  final String body;
  final DateTime receivedAt;
  final bool isRead;
  final String category;

  const EmailMessage({
    required this.id,
    required this.from,
    required this.senderName,
    required this.senderEmail,
    required this.subject,
    required this.preview,
    required this.body,
    required this.receivedAt,
    this.isRead = false,
    this.category = 'Notice',
  });

  /// Robust RFC 5322 From-header parser that extracts the display name
  /// and falls back to the sender's email address if no display name is present.
  static ({String name, String email}) parseSender(String rawFrom) {
    final trimmed = rawFrom.trim();
    if (trimmed.isEmpty) {
      return (name: 'Unknown Sender', email: 'unknown@catsu.edu.ph');
    }

    // Matches formats like:
    // "Display Name" <user@domain.com>
    // 'Display Name' <user@domain.com>
    // Display Name <user@domain.com>
    // <user@domain.com>
    final angleBracketRegex = RegExp(r'^(?:["\x27]?([^"<>\x27]+)["\x27]?\s*)?<([^>]+)>$');
    final match = angleBracketRegex.firstMatch(trimmed);

    if (match != null) {
      final namePart = match.group(1)?.trim() ?? '';
      final emailPart = match.group(2)?.trim() ?? '';

      // If display name is present and non-empty, use it; otherwise fallback to email address
      final displayName = namePart.isNotEmpty ? namePart : emailPart;
      return (name: displayName, email: emailPart);
    }

    // If there are no angle brackets but contains an @ (plain email address)
    if (trimmed.contains('@')) {
      final cleanEmail = trimmed.replaceAll(RegExp(r'["\x27<>]'), '').trim();
      return (name: cleanEmail, email: cleanEmail);
    }

    // Fallback if plain text
    return (name: trimmed, email: '');
  }

  /// Factory constructor that automatically parses the [from] string into
  /// [senderName] (display name or email fallback) and [senderEmail].
  factory EmailMessage.create({
    required String id,
    required String from,
    required String subject,
    required String body,
    String? preview,
    DateTime? receivedAt,
    bool isRead = false,
    String category = 'Notice',
  }) {
    final parsed = parseSender(from);
    final autoPreview = preview ??
        (body.length > 90 ? '${body.substring(0, 90).trim()}...' : body);

    return EmailMessage(
      id: id,
      from: from,
      senderName: parsed.name,
      senderEmail: parsed.email,
      subject: subject,
      preview: autoPreview,
      body: body,
      receivedAt: receivedAt ?? DateTime.now(),
      isRead: isRead,
      category: category,
    );
  }

  EmailMessage copyWith({
    String? id,
    String? from,
    String? senderName,
    String? senderEmail,
    String? subject,
    String? preview,
    String? body,
    DateTime? receivedAt,
    bool? isRead,
    String? category,
  }) {
    return EmailMessage(
      id: id ?? this.id,
      from: from ?? this.from,
      senderName: senderName ?? this.senderName,
      senderEmail: senderEmail ?? this.senderEmail,
      subject: subject ?? this.subject,
      preview: preview ?? this.preview,
      body: body ?? this.body,
      receivedAt: receivedAt ?? this.receivedAt,
      isRead: isRead ?? this.isRead,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'from': from,
      'senderName': senderName,
      'senderEmail': senderEmail,
      'subject': subject,
      'preview': preview,
      'body': body,
      'receivedAt': receivedAt.toIso8601String(),
      'isRead': isRead,
      'category': category,
    };
  }

  factory EmailMessage.fromJson(Map<String, dynamic> json) {
    final rawFrom = json['from'] as String? ?? '';
    final parsed = parseSender(rawFrom);

    final storedName = json['senderName'] as String?;
    final senderName = (storedName != null && storedName.trim().isNotEmpty)
        ? storedName
        : parsed.name;

    final storedEmail = json['senderEmail'] as String?;
    final senderEmail = (storedEmail != null && storedEmail.trim().isNotEmpty)
        ? storedEmail
        : parsed.email;

    return EmailMessage(
      id: json['id'] as String,
      from: rawFrom,
      senderName: senderName,
      senderEmail: senderEmail,
      subject: json['subject'] as String? ?? 'No Subject',
      preview: json['preview'] as String? ?? '',
      body: json['body'] as String? ?? '',
      receivedAt: json['receivedAt'] != null
          ? DateTime.parse(json['receivedAt'] as String)
          : DateTime.now(),
      isRead: json['isRead'] as bool? ?? false,
      category: json['category'] as String? ?? 'Notice',
    );
  }
}
