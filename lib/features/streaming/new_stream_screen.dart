import 'package:flutter/material.dart';

import 'stream_network_screen.dart';

/// The body of the Network tab. HomeScreen keeps using this name; the screen itself
/// is now the Stream Network (Stream + live Channels), see stream_network_screen.dart.
class NewStreamScreen extends StatelessWidget {
  const NewStreamScreen({super.key});

  @override
  Widget build(BuildContext context) => const StreamNetworkScreen();
}
