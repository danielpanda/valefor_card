import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nfc_manager/nfc_manager.dart';

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: RFIDCardList(),
    );
  }
}

class RFIDCardList extends StatefulWidget {
  const RFIDCardList({super.key});

  @override
  _RFIDCardListState createState() => _RFIDCardListState();
}

class _RFIDCardListState extends State<RFIDCardList> {
  List<String> _rfidCards = [];
  String? _activeCard;

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  // Load RFID cards from local storage
  Future<void> _loadCards() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _rfidCards = prefs.getStringList('rfidCards') ?? [];
      _activeCard = prefs.getString('activeCard');
    });
  }

  // Save RFID cards to local storage
  Future<void> _saveCards() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('rfidCards', _rfidCards);
    await prefs.setString('activeCard', _activeCard ?? '');
  }

  // Add new RFID card
  void _addCard(String card) {
    setState(() {
      _rfidCards.add(card);
      _saveCards();
    });
  }

  // Delete an RFID card
  void _deleteCard(String card) {
    setState(() {
      _rfidCards.remove(card);
      if (_activeCard == card) {
        _activeCard = null;
      }
      _saveCards();
    });
  }

  // Set active RFID card
  void _setActiveCard(String card) {
    setState(() {
      _activeCard = card;
      _saveCards();
    });
  }

  // NFC Scan to add new RFID card
  Future<void> _showAddCardDialog() async {
    String newCard = '';

    try {
      bool isAvailable = await NfcManager.instance.isAvailable();
      if (!isAvailable) {
        _showMessage("NFC is not available on this device.");
        return;
      }

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const AlertDialog(
            title: Text('Waiting for RFID card...'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 20),
                Text('Please bring your card near the phone to scan.'),
              ],
            ),
          );
        },
      );

      await NfcManager.instance.startSession(
        onDiscovered: (NfcTag tag) async {
          // Extract data from the NFC tag
          var ndef = Ndef.from(tag);
          if (ndef == null) {
            Navigator.of(context).pop();
            _showMessage("Failed to read card.");
            NfcManager.instance.stopSession();
            return;
          }

          // Read the payload from the card (customize based on the card's structure)
          newCard = ndef.cachedMessage?.records.first.payload.toString() ?? 'Unknown Card';

          NfcManager.instance.stopSession();
          Navigator.of(context).pop(); // Close the waiting dialog

          if (newCard.isNotEmpty) {
            setState(() {
              _addCard(newCard); // Add card to the list and local storage
            });
            _showMessage("Card added: $newCard");
          } else {
            _showMessage("Failed to read card.");
          }
        },
      );
    } catch (e) {
      if (e is PlatformException && e.code == 'unavailable') {
        Navigator.of(context).pop();
        _showMessage("NFC is not available for this device.");
      } else {
        Navigator.of(context).pop();
        _showMessage("An error occurred: $e");
      }
    }
  }

  // Start NFC session to simulate using the active card
  Future<void> _startNFCSession() async {
    if (_activeCard == null) {
      _showMessage("No active card selected.");
      return;
    }

    try {
      // Check if NFC is available
      bool isAvailable = await NfcManager.instance.isAvailable();
      if (!isAvailable) {
        _showMessage("NFC is not available on this device.");
        return;
      }

      // Start NFC session
      NfcManager.instance.startSession(
        onDiscovered: (NfcTag tag) async {
          _showMessage("Using card: $_activeCard");

          // Stop the NFC session after handling the tag
          NfcManager.instance.stopSession();
        },
      );

      // Stop Session
      NfcManager.instance.stopSession();
    } catch (e) {
      // Handle the PlatformException for NFC unavailability
      if (e is PlatformException && e.code == 'unavailable') {
        _showMessage("NFC is not available for this device.");
      } else {
        _showMessage("An error occurred: $e");
      }
    }
  }

  // Helper to show messages
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('RFID Card Manager')),
      body: ListView.builder(
        itemCount: _rfidCards.length,
        itemBuilder: (context, index) {
          String card = _rfidCards[index];
          return ListTile(
            title: Text(card),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => _deleteCard(card),
                ),
                IconButton(
                  icon: Icon(Icons.check_circle, color: _activeCard == card ? Colors.green : null),
                  onPressed: () => _setActiveCard(card),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            onPressed: _showAddCardDialog,
            tooltip: 'Add RFID Card',
            child: const Icon(Icons.add),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            onPressed: _startNFCSession,
            tooltip: 'Use Active Card via NFC',
            child: const Icon(Icons.nfc),
          ),
        ],
      ),
    );
  }
}
