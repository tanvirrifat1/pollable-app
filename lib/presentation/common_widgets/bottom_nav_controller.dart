import 'package:get/get.dart';

class BottomNavController extends GetxController {
  final selectedIndex = 0.obs;
  final refreshCounts = <int, int>{
    0: 0,
    1: 0,
    2: 0,
    3: 0,
    4: 0,
  }.obs;

  void changeIndex(int index) {
    selectedIndex.value = index;
    refreshCounts[index] = (refreshCounts[index] ?? 0) + 1;
  }

  int refreshKeyFor(int index) {
    return refreshCounts[index] ?? 0;
  }
}