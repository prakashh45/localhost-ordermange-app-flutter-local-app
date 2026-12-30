import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class ProductIcon extends StatelessWidget {
  const ProductIcon({super.key, required this.name});
  final String name;
  @override
  Widget build(BuildContext context) {
    final text = name.toLowerCase();
    final icon = RegExp('coffee|tea|chai').hasMatch(text)
        ? Icons.coffee_outlined
        : RegExp('water|juice|soda|drink').hasMatch(text)
            ? Icons.local_drink_outlined
            : RegExp('beer|wine|whisky|whiskey|rum|vodka|stag|pride')
                    .hasMatch(text)
                ? Icons.local_bar_outlined
                : RegExp('pizza').hasMatch(text)
                    ? Icons.local_pizza_outlined
                    : RegExp('ice|dessert').hasMatch(text)
                        ? Icons.icecream_outlined
                        : Icons.restaurant_outlined;
    return Icon(icon, color: AppColors.dark, semanticLabel: 'Item');
  }
}
