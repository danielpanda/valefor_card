import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'dart:convert';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Valefor Card',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const RFIDCardList(),
    );
  }
}

class CardData {
  final String id;
  final String name;
  final String uid;
  final String type;
  final DateTime addedAt;

  CardData({
    required this.id,
    required this.name,
    required this.uid,
    required this.type,
    required this.addedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'uid': uid,
    'type': type,
    'addedAt': addedAt.toIso8601String(),
  };

  factory CardData.fromJson(Map<String, dynamic> json) => CardData(
    id: json['id'],
    name: json['name'],
    uid: json['uid'],
    type: json['type'],
    addedAt: DateTime.parse(json['addedAt']),
  );
}

class RFIDCardList extends StatefulWidget {
  const RFIDCardList({super.key});

  @override
  State<RFIDCardList> createState() => _RFIDCardListState();
}

class _RFIDCardListState extends State<RFIDCardList> {
  List<CardData> _cards = [];
  String? _activeCardId;
  bool _isNfcAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkNfcAvailability();
    _loadCards();
  }

  Future<void> _checkNfcAvailability() async {
    try {
      bool isAvailable = await NfcManager.instance.isAvailable();
      setState(() {
        _isNfcAvailable = isAvailable;
      });
    } catch (e) {
      setState(() {
        _isNfcAvailable = false;
      });
    }
  }

  Future<void> _loadCards() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? cardsJson = prefs.getString('cards');
    if (cardsJson != null) {
      List<dynamic> cardsList = jsonDecode(cardsJson);
      setState(() {
        _cards = cardsList.map((e) => CardData.fromJson(e)).toList();
        _activeCardId = prefs.getString('activeCardId');
      });
    }
  }

  Future<void> _saveCards() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String cardsJson = jsonEncode(_cards.map((e) => e.toJson()).toList());
    await prefs.setString('cards', cardsJson);
    await prefs.setString('activeCardId', _activeCardId ?? '');
  }

  void _addCard(CardData card) {
    setState(() {
      _cards.add(card);
      _saveCards();
    });
  }

  void _deleteCard(String cardId) {
    setState(() {
      _cards.removeWhere((c) => c.id == cardId);
      if (_activeCardId == cardId) {
        _activeCardId = null;
      }
      _saveCards();
    });
  }

  void _setActiveCard(String cardId) {
    setState(() {
      _activeCardId = cardId;
      _saveCards();
    });
  }

  String _bytesToHex(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(':');
  }

  Future<void> _scanCard() async {
    if (!_isNfcAvailable) {
      _showMessage("NFC tidak tersedia di perangkat ini.");
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Scan Kartu'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.nfc, size: 80, color: Colors.blue),
              SizedBox(height: 20),
              Text('Tempelkan kartu ke belakang HP...'),
              SizedBox(height: 20),
              CircularProgressIndicator(),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                NfcManager.instance.stopSession();
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Batal'),
            ),
          ],
        );
      },
    );

    try {
      await NfcManager.instance.startSession(
        onDiscovered: (NfcTag tag) async {
          String uid = '';
          String cardType = 'Unknown';

          // Get tag data from the raw data map
          final tagData = tag.data;
          
          // Try to extract identifier from various tag types
          List<int>? identifier;
          
          if (tagData.containsKey('mifareclassic')) {
            final data = tagData['mifareclassic'] as Map<String, dynamic>?;
            identifier = (data?['identifier'] as List?)?.cast<int>();
            cardType = 'Mifare Classic';
          } else if (tagData.containsKey('mifareultralight')) {
            final data = tagData['mifareultralight'] as Map<String, dynamic>?;
            identifier = (data?['identifier'] as List?)?.cast<int>();
            cardType = 'Mifare Ultralight';
          } else if (tagData.containsKey('nfca')) {
            final data = tagData['nfca'] as Map<String, dynamic>?;
            identifier = (data?['identifier'] as List?)?.cast<int>();
            cardType = 'NFC-A';
          } else if (tagData.containsKey('nfcb')) {
            final data = tagData['nfcb'] as Map<String, dynamic>?;
            identifier = (data?['identifier'] as List?)?.cast<int>();
            cardType = 'NFC-B';
          } else if (tagData.containsKey('nfcf')) {
            final data = tagData['nfcf'] as Map<String, dynamic>?;
            identifier = (data?['identifier'] as List?)?.cast<int>();
            cardType = 'NFC-F (FeliCa)';
          } else if (tagData.containsKey('nfcv')) {
            final data = tagData['nfcv'] as Map<String, dynamic>?;
            identifier = (data?['identifier'] as List?)?.cast<int>();
            cardType = 'NFC-V';
          } else if (tagData.containsKey('isodep')) {
            final data = tagData['isodep'] as Map<String, dynamic>?;
            identifier = (data?['identifier'] as List?)?.cast<int>();
            cardType = 'ISO-DEP';
          } else if (tagData.containsKey('iso15693')) {
            final data = tagData['iso15693'] as Map<String, dynamic>?;
            identifier = (data?['identifier'] as List?)?.cast<int>();
            cardType = 'ISO 15693';
          } else if (tagData.containsKey('iso7816')) {
            final data = tagData['iso7816'] as Map<String, dynamic>?;
            identifier = (data?['identifier'] as List?)?.cast<int>();
            cardType = 'ISO 7816';
          }
          
          if (identifier != null && identifier.isNotEmpty) {
            uid = _bytesToHex(identifier);
          }

          await NfcManager.instance.stopSession();

          if (!mounted) return;
          Navigator.of(context).pop();

          if (uid.isEmpty) {
            _showMessage("Gagal membaca kartu.");
            return;
          }

          // Check if card already exists
          if (_cards.any((c) => c.uid == uid)) {
            _showMessage("Kartu ini sudah tersimpan.");
            return;
          }

          // Show dialog to name the card
          _showNameCardDialog(uid, cardType);
        },
        onError: (error) async {
          await NfcManager.instance.stopSession();
          if (!mounted) return;
          Navigator.of(context).pop();
          _showMessage("Error: ${error.message}");
        },
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      _showMessage("Error: $e");
    }
  }

  void _showNameCardDialog(String uid, String cardType) {
    final TextEditingController nameController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Beri Nama Kartu'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('UID: $uid', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              Text('Tipe: $cardType', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kartu',
                  hintText: 'Contoh: Kartu Kantor',
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                String name = nameController.text.trim();
                if (name.isEmpty) {
                  name = 'Kartu ${_cards.length + 1}';
                }
                
                final card = CardData(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: name,
                  uid: uid,
                  type: cardType,
                  addedAt: DateTime.now(),
                );
                
                _addCard(card);
                Navigator.of(dialogContext).pop();
                _showMessage("Kartu '$name' berhasil ditambahkan!");
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _showCardDetails(CardData card) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext sheetContext) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.credit_card, size: 40, color: Colors.blue),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      card.name,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _detailRow('UID', card.uid),
              _detailRow('Tipe', card.type),
              _detailRow('Ditambahkan', _formatDate(card.addedAt)),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: card.uid));
                      Navigator.of(sheetContext).pop();
                      _showMessage("UID disalin ke clipboard");
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Salin UID'),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _confirmDelete(card);
                    },
                    icon: const Icon(Icons.delete),
                    label: const Text('Hapus'),
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _confirmDelete(CardData card) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Kartu?'),
          content: Text('Yakin ingin menghapus "${card.name}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                _deleteCard(card.id);
                Navigator.of(dialogContext).pop();
                _showMessage("Kartu dihapus");
              },
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Valefor Card'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              Icons.nfc,
              color: _isNfcAvailable ? Colors.green : Colors.red,
            ),
            onPressed: () {
              _showMessage(_isNfcAvailable 
                ? "NFC tersedia dan aktif" 
                : "NFC tidak tersedia. Pastikan NFC diaktifkan di pengaturan.");
            },
            tooltip: _isNfcAvailable ? 'NFC Aktif' : 'NFC Tidak Aktif',
          ),
        ],
      ),
      body: _cards.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.credit_card_off, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Belum ada kartu tersimpan',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap tombol + untuk scan kartu baru',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _cards.length,
              itemBuilder: (context, index) {
                final card = _cards[index];
                final isActive = _activeCardId == card.id;
                
                return Card(
                  elevation: isActive ? 4 : 1,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: isActive 
                      ? const BorderSide(color: Colors.green, width: 2)
                      : BorderSide.none,
                  ),
                  child: InkWell(
                    onTap: () => _showCardDetails(card),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: isActive ? Colors.green[100] : Colors.blue[50],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.credit_card,
                              color: isActive ? Colors.green : Colors.blue,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        card.name,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    if (isActive)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.green,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          'AKTIF',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  card.uid,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                Text(
                                  card.type,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              isActive ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: isActive ? Colors.green : Colors.grey,
                            ),
                            onPressed: () => _setActiveCard(card.id),
                            tooltip: 'Set sebagai kartu aktif',
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _scanCard,
        icon: const Icon(Icons.nfc),
        label: const Text('Scan Kartu'),
      ),
    );
  }
}
