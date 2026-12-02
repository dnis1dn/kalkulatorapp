import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const ZakatApp());

const nisab = 7640144.0;
const tarifFidyah = 65000.0; // Tarif contoh; sesuaikan dengan ketetapan daerah.
const urlEmas = 'https://xaus.com/api/v1/spot?currency=IDR&unit=gram&compact=1';

String rupiah(num n) => n.round().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
double angka(String s) => double.tryParse(s.replaceAll(',', '')) ?? 0;

class KomaFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue value) {
    final raw = value.text.replaceAll(RegExp(r'\D'), '');
    final text = raw.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    final n = value.text.substring(0, value.selection.end.clamp(0, value.text.length).toInt())
        .replaceAll(RegExp(r'\D'), '').length;
    var pos = 0, count = 0;
    while (pos < text.length && count < n) {
      if (text[pos] != ',') count++;
      pos++;
    }
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: pos));
  }
}

class ZakatApp extends StatelessWidget {
  const ZakatApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Kalkulator Zakat',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  final riwayat = <String>[];
  final jenis = ['Zakat Penghasilan', 'Zakat Emas', 'Fidyah'];
  final ikon = [Icons.work_outline, Icons.workspace_premium_outlined, Icons.volunteer_activism_outlined];

  void buka(String nama) => Navigator.push(context, MaterialPageRoute(
        builder: (_) => HitungPage(jenis: nama, simpan: (s) => setState(() => riwayat.insert(0, s))),
      ));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(tab == 0 ? 'Kalkulator Zakat' : 'Riwayat'),
          actions: [if (tab == 1 && riwayat.isNotEmpty)
            IconButton(onPressed: () => setState(riwayat.clear), icon: const Icon(Icons.delete_outline))],
        ),
        body: tab == 0
            ? ListView(padding: const EdgeInsets.all(16), children: [
                const Text('Pilih Jenis Perhitungan', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                for (var i = 0; i < jenis.length; i++)
                  Card(child: ListTile(
                    leading: CircleAvatar(child: Icon(ikon[i])),
                    title: Text(jenis[i]),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => buka(jenis[i]),
                  )),
              ])
            : riwayat.isEmpty
                ? const Center(child: Text('Belum ada riwayat perhitungan'))
                : ListView(children: [for (final item in riwayat)
                    Card(child: ListTile(leading: const Icon(Icons.history), title: Text(item))) ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.calculate_outlined), label: 'Hitung'),
            NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
          ],
        ),
      );
}

class HitungPage extends StatefulWidget {
  const HitungPage({super.key, required this.jenis, required this.simpan});
  final String jenis;
  final ValueChanged<String> simpan;
  @override
  State<HitungPage> createState() => _HitungPageState();
}

class _HitungPageState extends State<HitungPage> {
  final form = GlobalKey<FormState>();
  final input = TextEditingController();
  double? hargaEmas;
  bool haul = false, loading = false;
  String? error;

  bool get emas => widget.jenis == 'Zakat Emas';
  bool get fidyah => widget.jenis == 'Fidyah';
  double get jumlah => angka(input.text);
  bool get belumNisab => emas ? jumlah > 0 && jumlah < 85 : !fidyah && jumlah > 0 && jumlah < nisab;
  double get hasil => emas
      ? (hargaEmas == null || jumlah < 85 || !haul ? 0 : jumlah * hargaEmas! * .025)
      : fidyah ? jumlah * tarifFidyah : jumlah * .025;
  String get teksHasil {
    if (input.text.isEmpty) return 'Masukkan angka';
    if (emas && hargaEmas == null) return loading ? 'Memuat harga emas...' : 'Harga belum tersedia';
    if (belumNisab) return 'Belum mencapai nisab';
    if (emas && !haul) return 'Belum memenuhi haul';
    return 'Rp ${rupiah(hasil)}';
  }

  @override
  void initState() { super.initState(); if (emas) muatEmas(); }

  Future<void> muatEmas() async {
    setState(() { loading = true; error = null; });
    try {
      final r = await http.get(Uri.parse(urlEmas)).timeout(const Duration(seconds: 12));
      final harga = jsonDecode(r.body)['xau']['price'];
      if (r.statusCode != 200 || harga is! num) throw Exception();
      if (mounted) setState(() => hargaEmas = harga.toDouble());
    } catch (_) {
      if (mounted) setState(() => error = 'Harga emas gagal dimuat. Periksa internet.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void pesan(String judul, String isi) => showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          icon: const Icon(Icons.info_outline, size: 32),
          title: Text(judul),
          content: Text(isi, textAlign: TextAlign.center),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Mengerti'))],
        ),
      );

  void simpan() {
    if (!form.currentState!.validate()) return;
    if (emas && hargaEmas == null) {
      pesan('Harga belum tersedia', 'Coba muat harga emas kembali.');
      return;
    }
    if (belumNisab) {
      pesan('Belum mencapai nisab', emas
          ? 'Nisab zakat emas adalah 85 gram. Emas belum mencapai batas minimum.'
          : 'Penghasilan bulanan belum mencapai nisab Rp ${rupiah(nisab)}.');
      return;
    }
    if (emas && !haul) {
      pesan('Belum memenuhi haul', 'Emas harus dimiliki selama satu tahun Hijriah.');
      return;
    }

    widget.simpan('${widget.jenis}: Rp ${rupiah(hasil)} • ${DateTime.now().toString().substring(0, 16)}');
    showDialog<void>(context: context, builder: (_) => AlertDialog(
      icon: const Icon(Icons.check_circle_outline, size: 34),
      title: const Text('Berhasil disimpan'),
      content: Text('Jumlah yang harus dibayar\nRp ${rupiah(hasil)}', textAlign: TextAlign.center),
      actions: [TextButton(onPressed: () { Navigator.pop(context); Navigator.pop(context); }, child: const Text('Selesai'))],
    ));
  }

  @override
  void dispose() { input.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.jenis)),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          if (emas) Card(child: Padding(padding: const EdgeInsets.all(16), child: loading
              ? const Row(children: [CircularProgressIndicator(), SizedBox(width: 12), Text('Memuat harga emas...')])
              : error != null
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(error!), TextButton(onPressed: muatEmas, child: const Text('Coba lagi'))])
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Harga emas otomatis (spot dunia)'),
                      Text('Rp ${rupiah(hargaEmas ?? 0)} / gram', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                      const Text('Harga indikatif, bukan harga buyback Antam.', style: TextStyle(fontSize: 11)),
                    ]))),
          Form(key: form, child: TextFormField(
            controller: input,
            keyboardType: TextInputType.numberWithOptions(decimal: emas),
            inputFormatters: emas ? [] : [KomaFormatter()],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: emas ? 'Berat emas (gram)' : fidyah ? 'Jumlah hari puasa' : 'Penghasilan per bulan',
              prefixText: !emas && !fidyah ? 'Rp ' : null,
              border: const OutlineInputBorder(),
            ),
            validator: (v) => angka(v ?? '') <= 0 ? 'Masukkan angka yang benar' : null,
          )),
          if (emas) CheckboxListTile(
            contentPadding: EdgeInsets.zero, value: haul,
            title: const Text('Emas sudah dimiliki selama 1 tahun'),
            onChanged: (v) => setState(() => haul = v ?? false),
          ),
          if (fidyah) Card(child: ListTile(
            title: const Text('Tarif fidyah per hari'),
            subtitle: const Text('Tarif contoh; sesuaikan dengan ketetapan daerah.'),
            trailing: Text('Rp ${rupiah(tarifFidyah)}', style: const TextStyle(fontWeight: FontWeight.bold)),
          )),
          if (!emas && !fidyah) const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Nisab bulanan acuan 2026: Rp 7,640,144', style: TextStyle(fontSize: 12)),
          ),
          Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Hasil Perhitungan'),
              const SizedBox(height: 6),
              Text(teksHasil, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
              if (emas && jumlah >= 85 && !haul) const Text('Menunggu syarat haul satu tahun.'),
              if (!emas && !fidyah) const Text('Nisab penghasilan: Rp 7,640,144 per bulan.'),
              if (fidyah) Text('Jumlah hari × Rp ${rupiah(tarifFidyah)}'),
            ],
          ))),
          const SizedBox(height: 14),
          FilledButton(onPressed: emas && (loading || hargaEmas == null) ? null : simpan, child: const Text('Simpan')),
        ]),
      );
}
