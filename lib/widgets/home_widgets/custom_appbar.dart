import 'package:material_ui/material_ui.dart';
import 'package:women_safety_app/utils/quotes.dart';

class CustomAppbar extends StatelessWidget {
  // const CustomAppbar({super.key});
  final Function? onTap;
  final int? quoteIndex;
  const CustomAppbar({this.onTap, this.quoteIndex});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      //make any widget click able
      onTap: () {
        onTap!();
      },
      child: Container(
        child: Text(
          quotes[quoteIndex ?? 0],
          style: const TextStyle(fontSize: 21),
        ),
      ),
    );
  }
}
