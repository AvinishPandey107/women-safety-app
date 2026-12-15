import 'package:material_ui/material_ui.dart';

class Pharmacycard extends StatelessWidget {
  final ValueChanged<String> onMapFunction;
  const Pharmacycard({super.key, required this.onMapFunction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 20,
      ), // Matches spacing from screen edge
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => onMapFunction('pharmacy'),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: SizedBox(
                height: 100,
                width: 120,
                child: Center(
                  child: Image.asset(
                    'assets/pharmacy.png',
                    height: 700,
                    width: 500,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pharmacy',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
