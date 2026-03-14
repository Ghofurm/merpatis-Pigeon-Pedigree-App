class Merpati {
  final int? id;
  final String nama;
  final String? ring;
  final int? idBapak;
  final int? idIbu;
  final String? bapakLuar;
  final String? ibuLuar;
  final String jenisKelamin;
  final String tanggalMenetas;
  final String warna;
  final String? status;
  final String? catatanSilsilahLuar;

  Merpati({
    this.id,
    required this.nama,
    this.ring,
    this.idBapak,
    this.idIbu,
    this.bapakLuar,
    this.ibuLuar,
    required this.jenisKelamin,
    required this.tanggalMenetas,
    required this.warna,
    this.status,
    this.catatanSilsilahLuar,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'ring': ring,
      'id_bapak': idBapak,
      'id_ibu': idIbu,
      'bapak_luar': bapakLuar,
      'ibu_luar': ibuLuar,
      'jenis_kelamin': jenisKelamin,
      'tanggal_menetas': tanggalMenetas,
      'warna': warna,
      'status': status,
      'catatan_silsilah_luar': catatanSilsilahLuar,
    };
  }

  factory Merpati.fromMap(Map<String, dynamic> map) {
    return Merpati(
      id: map['id'],
      nama: map['nama'],
      ring: map['ring'],
      idBapak: map['id_bapak'],
      idIbu: map['id_ibu'],
      bapakLuar: map['bapak_luar'],
      ibuLuar: map['ibu_luar'],
      jenisKelamin: map['jenis_kelamin'],
      tanggalMenetas: map['tanggal_menetas'],
      warna: map['warna'],
      status: map['status'],
      catatanSilsilahLuar: map['catatan_silsilah_luar'],
    );
  }
}
