/// A city to compute imsak and maghrib for. Picked by hand (no GPS) so
/// Fastise stays local-first.
class City {
  const City(this.id, this.name, this.province, this.lat, this.lng);

  final String id;
  final String name;
  final String province;

  /// Degrees; south and west are negative.
  final double lat;
  final double lng;

  static City? byId(String? id) {
    for (final c in indonesianCities) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// Provincial capitals and other large cities, with the city-centre
/// coordinates used for official prayer schedules (to ~1 arc-minute, which
/// moves times by well under a minute).
const indonesianCities = <City>[
  City('banda-aceh', 'Banda Aceh', 'Aceh', 5.5483, 95.3238),
  City('medan', 'Medan', 'Sumatera Utara', 3.5952, 98.6722),
  City('padang', 'Padang', 'Sumatera Barat', -0.9471, 100.4172),
  City('pekanbaru', 'Pekanbaru', 'Riau', 0.5071, 101.4478),
  City('batam', 'Batam', 'Kepulauan Riau', 1.1301, 104.0529),
  City('tanjung-pinang', 'Tanjung Pinang', 'Kepulauan Riau', 0.9186, 104.4554),
  City('jambi', 'Jambi', 'Jambi', -1.6101, 103.6131),
  City('palembang', 'Palembang', 'Sumatera Selatan', -2.9761, 104.7754),
  City('bengkulu', 'Bengkulu', 'Bengkulu', -3.7928, 102.2608),
  City(
    'pangkal-pinang',
    'Pangkal Pinang',
    'Bangka Belitung',
    -2.1291,
    106.1090,
  ),
  City('bandar-lampung', 'Bandar Lampung', 'Lampung', -5.4294, 105.2610),
  City('serang', 'Serang', 'Banten', -6.1200, 106.1503),
  City('tangerang', 'Tangerang', 'Banten', -6.1783, 106.6319),
  City('jakarta', 'Jakarta', 'DKI Jakarta', -6.1667, 106.8167),
  City('bogor', 'Bogor', 'Jawa Barat', -6.5950, 106.8166),
  City('depok', 'Depok', 'Jawa Barat', -6.4025, 106.7942),
  City('bekasi', 'Bekasi', 'Jawa Barat', -6.2383, 106.9756),
  City('bandung', 'Bandung', 'Jawa Barat', -6.9175, 107.6191),
  City('cirebon', 'Cirebon', 'Jawa Barat', -6.7063, 108.5570),
  City('tasikmalaya', 'Tasikmalaya', 'Jawa Barat', -7.3274, 108.2207),
  City('semarang', 'Semarang', 'Jawa Tengah', -6.9932, 110.4203),
  City('surakarta', 'Surakarta', 'Jawa Tengah', -7.5667, 110.8167),
  City('pekalongan', 'Pekalongan', 'Jawa Tengah', -6.8898, 109.6746),
  City('tegal', 'Tegal', 'Jawa Tengah', -6.8694, 109.1402),
  City('purwokerto', 'Purwokerto', 'Jawa Tengah', -7.4245, 109.2302),
  City('magelang', 'Magelang', 'Jawa Tengah', -7.4797, 110.2177),
  City('yogyakarta', 'Yogyakarta', 'DI Yogyakarta', -7.7956, 110.3695),
  City('surabaya', 'Surabaya', 'Jawa Timur', -7.2575, 112.7521),
  City('malang', 'Malang', 'Jawa Timur', -7.9833, 112.6167),
  City('kediri', 'Kediri', 'Jawa Timur', -7.8166, 112.0114),
  City('madiun', 'Madiun', 'Jawa Timur', -7.6298, 111.5239),
  City('jember', 'Jember', 'Jawa Timur', -8.1724, 113.7005),
  City('banyuwangi', 'Banyuwangi', 'Jawa Timur', -8.2192, 114.3691),
  City('denpasar', 'Denpasar', 'Bali', -8.6500, 115.2167),
  City('mataram', 'Mataram', 'Nusa Tenggara Barat', -8.5833, 116.1167),
  City('kupang', 'Kupang', 'Nusa Tenggara Timur', -10.1772, 123.6070),
  City('pontianak', 'Pontianak', 'Kalimantan Barat', -0.0263, 109.3425),
  City(
    'palangka-raya',
    'Palangka Raya',
    'Kalimantan Tengah',
    -2.2161,
    113.9135,
  ),
  City('banjarmasin', 'Banjarmasin', 'Kalimantan Selatan', -3.3186, 114.5944),
  City('samarinda', 'Samarinda', 'Kalimantan Timur', -0.5022, 117.1536),
  City('balikpapan', 'Balikpapan', 'Kalimantan Timur', -1.2379, 116.8529),
  City('tanjung-selor', 'Tanjung Selor', 'Kalimantan Utara', 2.8375, 117.3653),
  City('manado', 'Manado', 'Sulawesi Utara', 1.4748, 124.8421),
  City('gorontalo', 'Gorontalo', 'Gorontalo', 0.5435, 123.0568),
  City('palu', 'Palu', 'Sulawesi Tengah', -0.8917, 119.8707),
  City('mamuju', 'Mamuju', 'Sulawesi Barat', -2.6748, 118.8885),
  City('makassar', 'Makassar', 'Sulawesi Selatan', -5.1477, 119.4327),
  City('kendari', 'Kendari', 'Sulawesi Tenggara', -3.9985, 122.5129),
  City('ambon', 'Ambon', 'Maluku', -3.6954, 128.1814),
  City('ternate', 'Ternate', 'Maluku Utara', 0.7893, 127.3842),
  City('sofifi', 'Sofifi', 'Maluku Utara', 0.7372, 127.5588),
  City('sorong', 'Sorong', 'Papua Barat Daya', -0.8762, 131.2558),
  City('manokwari', 'Manokwari', 'Papua Barat', -0.8615, 134.0620),
  City('jayapura', 'Jayapura', 'Papua', -2.5337, 140.7181),
  City('merauke', 'Merauke', 'Papua Selatan', -8.4932, 140.4018),
];
