import 'package:project/helper/utils/generalImports.dart';

class MapDeliveredMarker extends StatefulWidget {
  const MapDeliveredMarker({Key? key}) : super(key: key);

  //MapMarker();

  @override
  MapDeliveredMarkerState createState() => MapDeliveredMarkerState();
}

class MapDeliveredMarkerState extends State<MapDeliveredMarker> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .center,
        children: <Widget>[
          Icon(
            Icons.location_on,
            color: context.colors.brandBackgroundDefault,
            size: 65,
          ),
        ],
      ),
    );
  }
}

class CustomClipPath extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(size.width, 0.0);
    path.lineTo(size.width / 2, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
