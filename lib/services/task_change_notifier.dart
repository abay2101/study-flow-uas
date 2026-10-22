import 'package:flutter/foundation.dart';

class TaskChangeNotifier {
  TaskChangeNotifier._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static void notifyChanged() {
    revision.value++;
  }
}
