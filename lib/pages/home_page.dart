import 'package:flutter/material.dart';
import '../models/merpati.dart';
import '../services/db_helper.dart';
import '../services/excel_service.dart';
import 'add_edit_merpati_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _sortBy = 'nama'; // Default sort by name
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Daftar Merpati'),
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.sort),
              onSelected: (String value) {
                setState(() {
                  _sortBy = value;
                });
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'nama',
                  child: Text('Urutkan: Nama (A-Z)'),
                ),
                const PopupMenuItem(
                  value: 'ring',
                  child: Text('Urutkan: Nomor Ring'),
                ),
              ],
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (String value) async {
                if (value == 'export') {
                  await ExcelService.exportToExcel(context);
                } else if (value == 'import') {
                  await ExcelService.importFromExcel(context);
                  if (context.mounted) {
                    setState(() {}); // Refresh list
                  }
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'export',
                  child: Row(
                    children: [
                      Icon(Icons.upload_file, color: Colors.blue),
                      SizedBox(width: 8),
                      Text('Ekspor ke Excel'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'import',
                  child: Row(
                    children: [
                      Icon(Icons.file_download, color: Colors.green),
                      SizedBox(width: 8),
                      Text('Impor dari Excel'),
                    ],
                  ),
                ),
              ],
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Indukan'),
              Tab(text: 'Anakan'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cari nama merpati...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildPigeonList(isIndukan: true),
                  _buildPigeonList(isIndukan: false),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AddEditMerpatiPage(),
              ),
            );
            if (result == true) {
              setState(() {}); // Segarkan list
            }
          },
          backgroundColor: Colors.green,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text(
            'Tambah',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPigeonList({required bool isIndukan}) {
    return FutureBuilder<List<Merpati>>(
      future: isIndukan
          ? DbHelper.instance.getIndukan()
          : DbHelper.instance.getAnakan(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 80,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'Belum ada data',
                  style: TextStyle(fontSize: 20, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        List<Merpati> list = snapshot.data!;

        // Filter by search query
        if (_searchQuery.isNotEmpty) {
          list = list.where((m) {
            return m.nama.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();
        }

        // Sorting logic
        if (_sortBy == 'nama') {
          list.sort(
            (a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
          );
        } else if (_sortBy == 'ring') {
          list.sort(
            (a, b) => (a.ring ?? '').toLowerCase().compareTo(
              (b.ring ?? '').toLowerCase(),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final merpati = list[index];
            final bool isJantan =
                merpati.jenisKelamin.toLowerCase().contains('jantan') ||
                merpati.jenisKelamin.toLowerCase() == 'm';

            return Card(
              elevation: 4,
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              color: isJantan ? Colors.blue[50] : Colors.pink[50],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                onTap: () => _showDetailDialog(context, merpati, isJantan),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              merpati.nama,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isJantan
                                  ? Colors.blue[200]
                                  : Colors.pink[200],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              merpati.jenisKelamin,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      _buildInfoRow(
                        Icons.confirmation_number_outlined,
                        'Ring: ${merpati.ring ?? '-'}',
                      ),
                      _buildInfoRow(
                        Icons.palette_outlined,
                        'Warna: ${merpati.warna}',
                      ),
                      _buildInfoRow(
                        Icons.calendar_today_outlined,
                        'Tgl Menetas: ${merpati.tanggalMenetas}',
                      ),
                      if (merpati.status != null && merpati.status!.isNotEmpty)
                        _buildInfoRow(
                          Icons.info_outline,
                          'Status: ${merpati.status}',
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[700]),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 18))),
        ],
      ),
    );
  }

  void _showDetailDialog(BuildContext context, Merpati merpati, bool isJantan) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: isJantan
                      ? Colors.blue[100]
                      : Colors.pink[100],
                  child: Icon(
                    Icons.flutter_dash, // Using a bird-like icon
                    size: 40,
                    color: isJantan ? Colors.blue[800] : Colors.pink[800],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  merpati.nama,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Divider(),
                _buildDialogInfoRow('Ring:', merpati.ring ?? '-'),
                _buildDialogInfoRow('Status:', merpati.status ?? '-'),

                // Fetch and display parents' names
                FutureBuilder<Merpati?>(
                  future: merpati.idBapak != null
                      ? DbHelper.instance.getMerpatiById(merpati.idBapak!)
                      : Future.value(null),
                  builder: (context, snapshot) {
                    final bapakName = merpati.bapakLuar != null && merpati.bapakLuar!.isNotEmpty
                        ? '${merpati.bapakLuar} (Indukan Luar)'
                        : (snapshot.data?.nama ?? '-');
                    return _buildDialogInfoRow('Induk Jantan:', bapakName);
                  },
                ),
                FutureBuilder<Merpati?>(
                  future: merpati.idIbu != null
                      ? DbHelper.instance.getMerpatiById(merpati.idIbu!)
                      : Future.value(null),
                  builder: (context, snapshot) {
                    final ibuName = merpati.ibuLuar != null && merpati.ibuLuar!.isNotEmpty
                        ? '${merpati.ibuLuar} (Indukan Luar)'
                        : (snapshot.data?.nama ?? '-');
                    return _buildDialogInfoRow('Induk Betina:', ibuName);
                  },
                ),
                _buildDialogInfoRow(
                  'Catatan:',
                  merpati.catatanSilsilahLuar ?? '-',
                ),

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              AddEditMerpatiPage(merpati: merpati),
                        ),
                      );
                      if (result == true) {
                        setState(() {}); // Segarkan list
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Edit Data',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _confirmDelete(context, merpati),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Hapus Data',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Tutup',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDialogInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 16))),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, Merpati merpati) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Hapus'),
          content: Text('Apakah Anda yakin ingin menghapus data "${merpati.nama}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                if (merpati.id != null) {
                  await DbHelper.instance.deleteMerpati(merpati.id!);
                  if (context.mounted) {
                    Navigator.pop(context); // Tutup dialog konfirmasi
                    Navigator.pop(context); // Tutup dialog detail
                    setState(() {}); // Segarkan list
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Data berhasil dihapus!'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text('Hapus', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }
}
