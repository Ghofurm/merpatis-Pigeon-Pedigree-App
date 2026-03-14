import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/merpati.dart';
import '../services/db_helper.dart';

class AddEditMerpatiPage extends StatefulWidget {
  final Merpati? merpati;

  const AddEditMerpatiPage({super.key, this.merpati});

  @override
  State<AddEditMerpatiPage> createState() => _AddEditMerpatiPageState();
}

class _AddEditMerpatiPageState extends State<AddEditMerpatiPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _ringController = TextEditingController();
  final TextEditingController _warnaController = TextEditingController();
  final TextEditingController _statusController =
      TextEditingController(); // optional
  final TextEditingController _catatanController =
      TextEditingController(); // optional
  final TextEditingController _bapakLuarController = TextEditingController();
  final TextEditingController _ibuLuarController = TextEditingController();

  bool _isIndukan = true;

  String _selectedGender = 'Belum diketahui';
  final List<String> _genderOptions = ['Jantan', 'Betina', 'Belum diketahui'];

  DateTime _selectedDate = DateTime.now();
  String _dateString = '';

  int? _selectedIdBapak;
  int? _selectedIdIbu;

  List<Merpati> _listJantan = [];
  List<Merpati> _listBetina = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadParents();

    if (widget.merpati != null) {
      // Edit Mode
      final m = widget.merpati!;
      _namaController.text = m.nama;
      _ringController.text = m.ring ?? '';
      _warnaController.text = m.warna;
      _statusController.text = m.status ?? '';
      _catatanController.text = m.catatanSilsilahLuar ?? '';
      _bapakLuarController.text = m.bapakLuar ?? '';
      _ibuLuarController.text = m.ibuLuar ?? '';
      
      // Determine if it was saved as Indukan
      if (m.idBapak == null && m.idIbu == null) {
        _isIndukan = true;
      } else {
        _isIndukan = false;
      }

      // Set valid gender from option or fallback
      if (_genderOptions.contains(m.jenisKelamin)) {
        _selectedGender = m.jenisKelamin;
      } else {
        String lowerJk = m.jenisKelamin.toLowerCase();
        if (lowerJk.contains('jantan') || lowerJk == 'm') {
          _selectedGender = 'Jantan';
        } else if (lowerJk.contains('betina') || lowerJk == 'f') {
          _selectedGender = 'Betina';
        } else {
          _selectedGender = 'Belum diketahui';
        }
      }

      // Parse date
      try {
        if (m.tanggalMenetas.contains('-')) {
          _selectedDate = DateFormat('dd-MM-yyyy').parse(m.tanggalMenetas);
        } else {
          _selectedDate = DateTime.parse(m.tanggalMenetas);
        }
      } catch (e) {
        _selectedDate = DateTime.now();
      }

      _selectedIdBapak = m.idBapak;
      _selectedIdIbu = m.idIbu;
    }

    _dateString = DateFormat('dd-MM-yyyy').format(_selectedDate);
  }

  Future<void> _loadParents() async {
    final allMerpati = await DbHelper.instance.getAllMerpati();
    setState(() {
      _listJantan = allMerpati.where((m) {
        String jk = m.jenisKelamin.toLowerCase();
        // Skip current pigeon to avoid making it its own parent
        if (widget.merpati != null && m.id == widget.merpati!.id) return false;
        return jk.contains('jantan') || jk == 'm';
      }).toList();

      _listBetina = allMerpati.where((m) {
        String jk = m.jenisKelamin.toLowerCase();
        if (widget.merpati != null && m.id == widget.merpati!.id) return false;
        return jk.contains('betina') || jk == 'f';
      }).toList();

      _isLoading = false;
    });
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.blue[700]!, // header background color
              onPrimary: Colors.white, // header text color
              onSurface: Colors.black, // body text color
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateString = DateFormat('dd-MM-yyyy').format(_selectedDate);
      });
    }
  }

  Future<void> _saveData() async {
    if (_formKey.currentState!.validate()) {
      final merpatiData = Merpati(
        id: widget.merpati?.id, // if editing, keep the same IDE
        nama: _namaController.text.trim(),
        ring: _ringController.text.trim(),
        warna: _warnaController.text.trim(),
        jenisKelamin: _selectedGender,
        tanggalMenetas: _isIndukan ? '-' : _dateString,
        status: _statusController.text.trim().isEmpty
            ? null
            : _statusController.text.trim(),
        catatanSilsilahLuar: _catatanController.text.trim().isEmpty
            ? null
            : _catatanController.text.trim(),
        idBapak: _isIndukan ? null : _selectedIdBapak,
        idIbu: _isIndukan ? null : _selectedIdIbu,
        bapakLuar: _isIndukan ? (_bapakLuarController.text.trim().isEmpty ? null : _bapakLuarController.text.trim()) : null,
        ibuLuar: _isIndukan ? (_ibuLuarController.text.trim().isEmpty ? null : _ibuLuarController.text.trim()) : null,
      );

      try {
        if (widget.merpati == null) {
          await DbHelper.instance.createMerpati(merpatiData);
        } else {
          await DbHelper.instance.updateMerpati(merpatiData);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data berhasil disimpan!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // true indicates successful update/add
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal menyimpan: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  InputDecoration _buildInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(width: 2, color: Colors.blueAccent),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(width: 2, color: Colors.grey),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(width: 2, color: Colors.blueAccent),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isEdit = widget.merpati != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Data Merpati' : 'Tambah Merpati Baru'),
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _confirmDelete(context),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Kategori Toggle
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(left: 8.0, top: 4.0),
                            child: Text('Kategori Merpati:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue)),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
                            child: SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment<bool>(
                                  value: true,
                                  label: Text('Indukan'),
                                  icon: Icon(Icons.psychology),
                                ),
                                ButtonSegment<bool>(
                                  value: false,
                                  label: Text('Anakan'),
                                  icon: Icon(Icons.child_care),
                                ),
                              ],
                              selected: <bool>{_isIndukan},
                              onSelectionChanged: (Set<bool> newSelection) {
                                setState(() {
                                  _isIndukan = newSelection.first;
                                });
                              },
                              style: SegmentedButton.styleFrom(
                                backgroundColor: Colors.white,
                                selectedBackgroundColor: Colors.blue[100],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Basic Info Section
                    TextFormField(
                      controller: _namaController,
                      decoration: _buildInputDecoration('Nama Merpati *'),
                      style: const TextStyle(fontSize: 18),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nama wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 20),

                    TextFormField(
                      controller: _ringController,
                      decoration: _buildInputDecoration(
                        'Nomor Ring (Opsional)',
                      ),
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(height: 20),

                    TextFormField(
                      controller: _warnaController,
                      decoration: _buildInputDecoration('Warna Bulu *'),
                      style: const TextStyle(fontSize: 18),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Warna wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 20),

                    // Gender Dropdown
                    DropdownButtonFormField<String>(
                      initialValue: _selectedGender,
                      decoration: _buildInputDecoration('Jenis Kelamin *'),
                      items: _genderOptions.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(
                            value,
                            style: const TextStyle(fontSize: 18),
                          ),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _selectedGender = newValue!;
                        });
                      },
                    ),
                    const SizedBox(height: 20),

                    // Date Picker
                    if (!_isIndukan) ...[
                      InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: _buildInputDecoration('Tanggal Menetas *'),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _dateString,
                                style: const TextStyle(fontSize: 18),
                              ),
                              const Icon(
                                Icons.calendar_today,
                                color: Colors.blue,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],

                    // Parent Selection
                    if (_isIndukan) ...[
                      const Text(
                        'Data Indukan Luar (Opsional)',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _bapakLuarController,
                        decoration: _buildInputDecoration('Nama Induk Jantan (Luar)'),
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _ibuLuarController,
                        decoration: _buildInputDecoration('Nama Induk Betina (Luar)'),
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(height: 30),
                    ] else ...[
                      const Text(
                        'Data Indukan (Silsilah)',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 12),

                      DropdownButtonFormField<int?>(
                      initialValue: _selectedIdBapak,
                      decoration: _buildInputDecoration(
                        'Pilih Induk Jantan (Bapak)',
                      ),
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            '--- Tidak Ada / Indukan Luar ---',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                        ..._listJantan.map((Merpati p) {
                          return DropdownMenuItem<int?>(
                            value: p.id,
                            child: Text(
                              '${p.nama} (${p.ring})',
                              style: const TextStyle(fontSize: 16),
                            ),
                          );
                        }),
                      ],
                      onChanged: (newValue) {
                        setState(() {
                          _selectedIdBapak = newValue;
                        });
                      },
                    ),
                    const SizedBox(height: 20),

                    DropdownButtonFormField<int?>(
                      initialValue: _selectedIdIbu,
                      decoration: _buildInputDecoration(
                        'Pilih Induk Betina (Ibu)',
                      ),
                      isExpanded: true,
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            '--- Tidak Ada / Indukan Luar ---',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                        ..._listBetina.map((Merpati p) {
                          return DropdownMenuItem<int?>(
                            value: p.id,
                            child: Text(
                              '${p.nama} (${p.ring})',
                              style: const TextStyle(fontSize: 16),
                            ),
                          );
                        }),
                      ],
                      onChanged: (newValue) {
                        setState(() {
                          _selectedIdIbu = newValue;
                        });
                      },
                    ),
                    const SizedBox(height: 30),
                    ],

                    // Optional Fields
                    const Text(
                      'Data Tambahan (Opsional)',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _statusController,
                      decoration: _buildInputDecoration('Status'),
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(height: 20),

                    TextFormField(
                      controller: _catatanController,
                      decoration: _buildInputDecoration('Catatan Khusus'),
                      style: const TextStyle(fontSize: 18),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 40),

                    // Save Button
                    ElevatedButton(
                      onPressed: _saveData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[600],
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 4,
                      ),
                      child: Text(
                        isEdit ? 'SIMPAN PERUBAHAN' : 'SIMPAN DATA',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Hapus'),
          content: Text(
            'Apakah Anda yakin ingin menghapus data "${widget.merpati!.nama}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                await DbHelper.instance.deleteMerpati(widget.merpati!.id!);
                if (context.mounted) {
                  Navigator.pop(context); // Tutup dialog
                  Navigator.pop(
                    context,
                    true,
                  ); // Kembali ke Home dengan result true
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Data berhasil dihapus!'),
                      backgroundColor: Colors.red,
                    ),
                  );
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
