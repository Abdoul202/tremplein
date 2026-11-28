import 'dart:typed_data';

import 'package:equatable/equatable.dart';

class UploadLimits {
  const UploadLimits._();

  static const int maxBytes = 5 * 1024 * 1024;
  static const String contentType = 'application/pdf';
  static const String extension = 'pdf';
}

class PickedCv extends Equatable {
  const PickedCv({required this.name, required this.bytes, required this.size});

  final String name;
  final Uint8List bytes;
  final int size;

  bool get isPdfName =>
      name.toLowerCase().endsWith('.${UploadLimits.extension}');

  bool get hasPdfSignature {
    if (bytes.length < 5) {
      return false;
    }
    return String.fromCharCodes(bytes.getRange(0, 5)) == '%PDF-';
  }

  bool get isPdf => isPdfName && hasPdfSignature;

  bool get isWithinLimit => size > 0 && size <= UploadLimits.maxBytes;

  @override
  List<Object?> get props => [name, bytes, size];
}
