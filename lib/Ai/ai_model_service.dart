
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class HandPreprocessing {
  List<List<List<double>>> prepareDataForModel(List<dynamic> landmarks, bool isRightHand) {
    List<double> flattened = [];
    for (var point in landmarks) {
      double x = point.x; 
      double y = point.y;
      double z = point.z;
      if (isRightHand) x = -x; 
      flattened.addAll([x, y, z]);
    }
    double maxVal = 0;
    if (flattened.isNotEmpty) {
      maxVal = flattened.map((e) => e.abs()).reduce((a, b) => a > b ? a : b);
    }
    if (maxVal > 0) {
      for (int i = 0; i < flattened.length; i++) {
        flattened[i] /= maxVal;
      }
    }
    List<List<double>> sequenceOf23 = List.generate(23, (index) => flattened);
    return [sequenceOf23];
  }
}

class AiModelService {
  Interpreter? _interpreter;
  Map<String, dynamic>? _labels;
  int _outputSize = 33;

Future<void> loadModel({bool isArabic = true}) async {
  try {
    String modelPath = isArabic ? 'asset/models/arsl_model.tflite' : 'asset/models/asl_model.tflite';
    _outputSize = isArabic ? 33 : 28;

    final options = InterpreterOptions();
    
    // ده السطر اللي هينادي على الـ Flex Ops اللي ضفناها في الـ Gradle
    options.addDelegate(TfLiteFlexDelegate()); 

    _interpreter = await Interpreter.fromAsset(modelPath, options: options);
    
    print('✅ 1. تم تحميل الموديل بنجاح');
    await _loadLabels(isArabic: isArabic);
  } catch (e) {
    print('❌ خطأ كارثي في تحميل الموديل: $e');
  }
}

  Future<void> _loadLabels({required bool isArabic}) async {
    try {
      String labelPath = isArabic ? 'asset/models/Arabic_labels.json' : 'asset/models/English_labels.json';
      String jsonString = await rootBundle.loadString(labelPath);
      _labels = jsonDecode(jsonString);
      print('✅ 2. تم تحميل ملف الكلمات (Labels) بنجاح');
    } catch (e) {
      print('❌ خطأ كارثي في قراءة ملف الـ JSON: $e');
    }
  }

  Future<String?> predictShape(List<List<List<double>>> inputSequence) async {
    if (_interpreter == null) return null;
    if (_labels == null) return null;

    try {
      var outputBuffer = List.filled(1 * _outputSize, 0.0).reshape([1, _outputSize]);
      _interpreter!.run(inputSequence, outputBuffer);

      List<double> probabilities = outputBuffer[0];
      double maxProbability = 0;
      int maxIndex = 0;

      for (int i = 0; i < probabilities.length; i++) {
        if (probabilities[i] > maxProbability) {
          maxProbability = probabilities[i];
          maxIndex = i;
        }
      }

      String currentPrediction = _labels![maxIndex.toString()] ?? "غير معروف";
      print('🧠 الموديل حلل وبيقول: [$currentPrediction] بنسبة ${(maxProbability * 100).toStringAsFixed(1)}%');

      if (maxProbability >= 0.3) { 
        return currentPrediction;
      }
      return null; 
    } catch (e) {
      print('❌ حدث خطأ جوه عملية التوقع: $e');
      return null;
    }
  }

  void dispose() {
    _interpreter?.close();
  }
}
