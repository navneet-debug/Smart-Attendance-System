import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceService {
  Interpreter? interpreter;

  Future<void> loadModel() async {
    if (kIsWeb) return;

    try {
      final data = await rootBundle.load('assets/models/mobile_facenet.tflite');
      final modelBytes = data.buffer.asUint8List();
      final options = InterpreterOptions()..threads = 2;
      interpreter = Interpreter.fromBuffer(modelBytes, options: options);
      interpreter!.allocateTensors();
    } catch (e) {
      if (kDebugMode) print('Failed to load model: $e');
      rethrow;
    }
  }

  Future<img.Image?> extractFace(String path) async {
    if (kIsWeb) return null;

    final detector = FaceDetector(options: FaceDetectorOptions());
    final inputImage = InputImage.fromFilePath(path);
    final faces = await detector.processImage(inputImage);

    if (faces.isEmpty) {
      detector.close();
      return null;
    }

    final bytes = await File(path).readAsBytes();
    final original = img.decodeImage(bytes);

    final face = faces.first.boundingBox;
    final x = face.left.toInt().clamp(0, original!.width - 1);
    final y = face.top.toInt().clamp(0, original.height - 1);
    final w = face.width.toInt().clamp(1, original.width - x);
    final h = face.height.toInt().clamp(1, original.height - y);

    final cropped = img.copyCrop(original, x: x, y: y, width: w, height: h);
    detector.close();
    return cropped;
  }

  List<double> getEmbedding(img.Image image) {
    if (interpreter == null) throw StateError('loadModel first');

    final inputTensor = interpreter!.getInputTensor(0);
    final outputTensor = interpreter!.getOutputTensor(0);

    if (kDebugMode) {
      // ignore: avoid_print
      print('FaceNet input: shape=${inputTensor.shape} type=${inputTensor.type}');
      // ignore: avoid_print
      print('FaceNet output: shape=${outputTensor.shape} type=${outputTensor.type}');
    }

    final inputShape = inputTensor.shape;
    final outputShape = outputTensor.shape;

    // Expected: [1, H, W, 3]
    if (inputShape.length != 4) {
      throw StateError('Unexpected input tensor shape: $inputShape');
    }
    final batch = inputShape[0];
    final height = inputShape[1];
    final width = inputShape[2];
    final channels = inputShape[3];
    if (batch != 1 || channels != 3) {
      throw StateError('Unsupported input tensor shape: $inputShape');
    }

    // Expected: [1, N]
    if (outputShape.length != 2 || outputShape[0] != 1) {
      throw StateError('Unexpected output tensor shape: $outputShape');
    }
    final embeddingSize = outputShape[1];

    final resized = img.copyResize(
      image,
      width: width,
      height: height,
      interpolation: img.Interpolation.cubic,
    );

    if (inputTensor.type == TensorType.uint8) {
      final input = List.generate(
        1,
        (_) => List.generate(
          height,
          (_) => List.generate(
            width,
            (_) => List<int>.filled(3, 0),
          ),
        ),
      );
      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          final pixel = resized.getPixelSafe(x, y);
          input[0][y][x][0] = pixel.r.clamp(0, 255).toInt();
          input[0][y][x][1] = pixel.g.clamp(0, 255).toInt();
          input[0][y][x][2] = pixel.b.clamp(0, 255).toInt();
        }
      }

      final output = List.generate(1, (_) => List<double>.filled(embeddingSize, 0.0));
      interpreter!.run(input, output);
      return List<double>.from(output[0]);
    } else {
      final input = List.generate(
        1,
        (_) => List.generate(
          height,
          (_) => List.generate(
            width,
            (_) => List<double>.filled(3, 0.0),
          ),
        ),
      );
      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          final pixel = resized.getPixelSafe(x, y);
          input[0][y][x][0] = (pixel.r / 255.0) - 0.5;
          input[0][y][x][1] = (pixel.g / 255.0) - 0.5;
          input[0][y][x][2] = (pixel.b / 255.0) - 0.5;
        }
      }

      final output = List.generate(1, (_) => List<double>.filled(embeddingSize, 0.0));
      interpreter!.run(input, output);
      return List<double>.from(output[0]);
    }
  }

  double compare(List<double> e1, List<double> e2) {
    var sum = 0.0;
    for (var i = 0; i < e1.length && i < e2.length; i++) {
      final diff = e1[i] - e2[i];
      sum += diff * diff;
    }
    return sum;
  }

  bool isMatch(List<double> e1, List<double> e2, {double threshold = 1.0}) =>
      compare(e1, e2) < threshold;

  void dispose() => interpreter?.close();
}
