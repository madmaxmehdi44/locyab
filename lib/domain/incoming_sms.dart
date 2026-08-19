/// Represents a received SMS message from the Android platform.
///
/// Pure Dart, no Android imports. Used by the SMS service abstraction.
class IncomingSms {
  /// Sender's phone number.
  final String sender;

  /// Message body text.
  final String body;

  /// Timestamp when the SMS was received, in milliseconds since epoch,
  /// or null if not available.
  final int? timestampMillis;

  const IncomingSms({
    required this.sender,
    required this.body,
    this.timestampMillis,
  });

  @override
  String toString() =>
      'IncomingSms(sender: $sender, body: $body, timestampMillis: $timestampMillis)';

  @override
  bool operator ==(Object other) =>
      other is IncomingSms &&
      sender == other.sender &&
      body == other.body &&
      timestampMillis == other.timestampMillis;

  @override
  int get hashCode => Object.hash(sender, body, timestampMillis);
}

/// Platform permission state for SMS.
enum SmsPermissionState {
  /// Permission not yet requested.
  notDetermined,

  /// Permission granted.
  granted,

  /// Permission denied (can be re-requested).
  denied,

  /// Permission permanently denied (must use system settings).
  permanentlyDenied,
}

/// Data for a single SMS segment from a multipart message.
///
/// Used for assembling multipart SMS on the Dart side.
class SmsSegmentData {
  /// Reference number identifying which message this segment belongs to.
  final int referenceNumber;

  /// Sequence index of this segment (0-based).
  final int sequenceIndex;

  /// Total number of segments in the message.
  final int totalSegments;

  /// Sender phone number.
  final String sender;

  /// Segment body text.
  final String body;

  /// Timestamp in milliseconds since epoch, or null.
  final int? timestampMillis;

  const SmsSegmentData({
    required this.referenceNumber,
    required this.sequenceIndex,
    required this.totalSegments,
    required this.sender,
    required this.body,
    this.timestampMillis,
  });

  bool get isLast => sequenceIndex == totalSegments - 1;

  @override
  bool operator ==(Object other) =>
      other is SmsSegmentData &&
      referenceNumber == other.referenceNumber &&
      sequenceIndex == other.sequenceIndex &&
      totalSegments == other.totalSegments &&
      sender == other.sender &&
      body == other.body &&
      timestampMillis == other.timestampMillis;

  @override
  int get hashCode => Object.hash(
    referenceNumber,
    sequenceIndex,
    totalSegments,
    sender,
    body,
    timestampMillis,
  );
}

/// Assembles multipart SMS segments into complete messages.
///
/// Android may deliver a long SMS as multiple segments. This assembler
/// buffers segments by reference number and emits complete messages when
/// all segments are received.
///
/// Duplicate segments (same reference + sequence) are deduplicated.
class SmsMultipartAssembler {
  final Map<int, Map<int, SmsSegmentData>> _segments = {};
  final Set<int> _seenReferences = {};

  /// Add a segment. Returns the assembly state for the corresponding message.
  SmsAssemblyState addSegment(SmsSegmentData segment) {
    final refSegments = _segments.putIfAbsent(
      segment.referenceNumber,
      () => {},
    );

    // Deduplicate: if we already have this exact segment, ignore.
    if (refSegments.containsKey(segment.sequenceIndex)) {
      return _computeState(segment.referenceNumber);
    }

    refSegments[segment.sequenceIndex] = segment;
    _seenReferences.add(segment.referenceNumber);

    return _computeState(segment.referenceNumber);
  }

  /// Returns the assembled IncomingSms for the given reference number,
  /// or null if not all segments have been received or assembly failed.
  IncomingSms? getCompletedMessage(int referenceNumber) {
    final state = _computeState(referenceNumber);
    if (state != SmsAssemblyState.complete) return null;

    final segments = _segments[referenceNumber]?.values.toList();
    if (segments == null || segments.isEmpty) return null;

    segments.sort((a, b) => a.sequenceIndex.compareTo(b.sequenceIndex));

    final body = segments.map((s) => s.body).join();
    final sender = segments.first.sender;
    final timestamps =
        segments.map((s) => s.timestampMillis).whereType<int>().toList()
          ..sort();
    final timestampMillis = timestamps.isNotEmpty ? timestamps.first : null;

    // Clean up: remove assembled segments
    _segments.remove(referenceNumber);
    _seenReferences.remove(referenceNumber);

    return IncomingSms(
      sender: sender,
      body: body,
      timestampMillis: timestampMillis,
    );
  }

  /// Returns all currently completed messages, in order of completion.
  List<IncomingSms> getCompletedMessages() {
    final completed = <IncomingSms>[];
    final refs = _segments.keys.toList(growable: false);
    for (final ref in refs) {
      final msg = getCompletedMessage(ref);
      if (msg != null) completed.add(msg);
    }
    return completed;
  }

  /// Returns true if we've seen this reference number before.
  bool hasReference(int referenceNumber) =>
      _seenReferences.contains(referenceNumber);

  int get totalSegmentsReceived =>
      _segments.values.fold(0, (sum, map) => sum + map.length);

  SmsAssemblyState _computeState(int referenceNumber) {
    final segments = _segments[referenceNumber];
    if (segments == null || segments.isEmpty) {
      return SmsAssemblyState.incomplete;
    }

    // Determine how many segments we expect.
    // Use the maximum totalSegments from any received segment for this reference.
    final expectedTotal = segments.values
        .map((s) => s.totalSegments)
        .reduce((a, b) => a > b ? a : b);

    final indices = segments.keys.toList(growable: false);
    if (indices.isEmpty) return SmsAssemblyState.incomplete;

    // If we have fewer actual segments than expectedTotal, incomplete.
    if (indices.length < expectedTotal) {
      return SmsAssemblyState.incomplete;
    }

    // Check for gaps in the range [0, expectedTotal-1].
    for (var i = 0; i < expectedTotal; i++) {
      if (!segments.containsKey(i)) {
        return SmsAssemblyState.failed;
      }
    }

    return SmsAssemblyState.complete;
  }
}

/// Result of assembling a multipart SMS.
enum SmsAssemblyState {
  /// Not enough segments received.
  incomplete,

  /// All segments received and message assembled.
  complete,

  /// Assembly failed (e.g. gap in segments).
  failed,
}
