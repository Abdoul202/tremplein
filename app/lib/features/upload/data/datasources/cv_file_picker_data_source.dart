import 'package:file_picker/file_picker.dart';

import '../../domain/entities/picked_cv.dart';
import '../exceptions/upload_exceptions.dart';

class CvFilePickerDataSource {
  CvFilePickerDataSource({Future<List<PlatformFile>> Function()? pickFiles})
    : _pickFiles = pickFiles ?? FilePicker.pickFiles;

  final Future<List<PlatformFile>> Function() _pickFiles;

  Future<PickedCv> pickCv() async {
    final files = await _pickFiles();
    if (files.isEmpty) {
      throw const CvPickCancelled();
    }
    final file = files.first;
    final bytes = await file.readAsBytes();
    final size = file.lengthSync() ?? bytes.length;
    return PickedCv(name: file.name, bytes: bytes, size: size);
  }
}
