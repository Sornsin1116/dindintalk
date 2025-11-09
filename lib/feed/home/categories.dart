import 'package:flutter/material.dart';

class Categories extends StatelessWidget {
  final int catId;
  final String categoryName;
  final bool isSelected;

  const Categories({
    super.key,
    required this.catId,
    required this.categoryName,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? Colors.amber[600] : Colors.grey[200],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Text(
          categoryName,
          style: TextStyle(
             fontSize: 14,
            color: isSelected ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }
}
