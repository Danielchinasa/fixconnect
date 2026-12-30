/// A structured, standardized Nigerian city-area entry used across both the
/// Customer and Artisan apps to prevent free-typed invalid locations at zero
/// API cost.
class CityAreaOption {
  /// Neighborhood / district name (e.g. `"Lugbe"`, `"Wuse II"`, `"Ikeja"`).
  final String area;

  /// Parent city / state (e.g. `"Abuja"`, `"Lagos"`).
  final String city;

  const CityAreaOption({required this.area, required this.city});

  /// Canonical storage & display format: `"Area, City"` (or `"City"` if
  /// city-wide / identical).
  String get displayLabel {
    final a = area.trim();
    final c = city.trim();
    if (c.isEmpty || a.toLowerCase() == c.toLowerCase()) return a;
    if (a.isEmpty) return c;
    return '$a, $c';
  }

  /// True when this entry represents a whole city rather than a specific area.
  bool get isWholeCity =>
      city.trim().isEmpty || area.trim().toLowerCase() == city.trim().toLowerCase();
}

/// Curated zero-cost directory of Nigerian areas grouped by supported city.
///
/// Works 100% offline with instant search and standardized names so customer
/// and artisan locations match consistently (e.g. `"Lugbe, Abuja"`).
class NigerianAreasCatalog {
  NigerianAreasCatalog._();

  static const Map<String, List<String>> areasByCity = {
    'Abuja': [
      'Lugbe',
      'Wuse',
      'Wuse 2',
      'Gwarinpa',
      'Maitama',
      'Asokoro',
      'Garki',
      'Jabi',
      'Utako',
      'Life Camp',
      'Kubwa',
      'Apo',
      'Lokogoma',
      'Gudu',
      'Guzape',
      'Jahi',
      'Mabushi',
      'Katampe',
      'Katampe Extension',
      'Dawaki',
      'Durumi',
      'Kaura',
      'Wuye',
      'Galadimawa',
      'Games Village',
      'Central Business District',
      'Karmo',
      'Karu',
      'Nyanya',
      'Mararaba',
      'Masaka',
      'Mpape',
      'Kuje',
      'Gwagwalada',
      'Bwari',
      'Dutse Alhaji',
      'Dei-Dei',
      'Zuba',
      'Karshi',
      'Orozo',
      'Idu',
      'Kado',
      'Mbora',
      'Dakibiyu',
      'Dakwo',
      'Kabusa',
      'Pyakasa',
      'Airport Road',
    ],
    'Lagos': [
      'Ikeja',
      'Ikeja GRA',
      'Lekki Phase 1',
      'Lekki',
      'Victoria Island',
      'Ikoyi',
      'Oniru',
      'Surulere',
      'Yaba',
      'Ajah',
      'Sangotedo',
      'Chevron',
      'Ikate',
      'Jakande',
      'VGC',
      'Gbagada',
      'Maryland',
      'Magodo',
      'Omole',
      'Ogba',
      'Agege',
      'Festac',
      'Amuwo Odofin',
      'Okota',
      'Isolo',
      'Oshodi',
      'Mushin',
      'Ilupeju',
      'Anthony',
      'Palmgrove',
      'Ogudu',
      'Ojota',
      'Ketu',
      'Mile 12',
      'Ojodu Berger',
      'Alimosho',
      'Egbeda',
      'Idimu',
      'Ikotun',
      'Ejigbo',
      'Ipaja',
      'Abule Egba',
      'Iyana Ipaja',
      'Ikorodu',
      'Apapa',
      'Lagos Island',
      'Ebute Metta',
      'Bariga',
      'Somolu',
      'Badagry',
      'Epe',
    ],
    'Port Harcourt': [
      'GRA Phase 1',
      'GRA Phase 2',
      'GRA Phase 3',
      'Rumuola',
      'Rumuokoro',
      'Rumuodara',
      'Rumuigbo',
      'Rumuokwuta',
      'Rumueme',
      'Rumuomasi',
      'Trans Amadi',
      'Peter Odili Road',
      'Ada George',
      'Woji',
      'Eliozu',
      'Choba',
      'Alakahia',
      'Rukpokwu',
      'D-Line',
      'Diobu',
      'Old GRA',
      'Eleme',
      'Oyigbo',
      'Elelenwo',
      'Abuloma',
      'Mgbuoba',
      'Stadium Road',
    ],
    'Ibadan': [
      'Bodija',
      'New Bodija',
      'Old Bodija',
      'Ring Road',
      'Oluyole',
      'Akobo',
      'Jericho',
      'Challenge',
      'Dugbe',
      'Mokola',
      'UI / Agbowo',
      'Sango',
      'Ojoo',
      'Iwo Road',
      'Moniya',
      'Apata',
      'Eleyele',
      'Bashorun',
      'Alakia',
      'Iyaganku',
      'Samonda',
      'Felele',
      'Ologuneru',
      'Kolapo Ishola',
    ],
    'Kano': [
      'Nassarawa GRA',
      'Sabon Gari',
      'Fagge',
      'Tarauni',
      'Gwale',
      'Dala',
      'Kumbotso',
      'Ungogo',
      'Bompai',
      'Hotoro',
      'Farm Centre',
      'Zoo Road',
      'Sharada',
      'Rijiyar Zaki',
      'Janbulo',
      'Kano Municipal',
      'Dorayi',
      'Panshekara',
    ],
    'Enugu': [
      'Independence Layout',
      'New Haven',
      'GRA',
      'Trans-Ekulu',
      'Achara Layout',
      'Uwani',
      'Abakpa Nike',
      'Emene',
      'Thinkers Corner',
      'Maryland',
      'Coal Camp',
      'Ogui',
      'Gariki',
      'Asata',
      'Golf Estate',
      'Centenary City',
      'Nsukka',
    ],
    'Kaduna': [
      'Barnawa',
      'Malali',
      'Ungwan Rimi',
      'Ungwan Sarki',
      'Sabon Tasha',
      'Narayi',
      'Kakuri',
      'Tudun Wada',
      'Kawo',
      'Rigasa',
      'Gonin Gora',
      'Kaduna GRA',
      'Millennium City',
      'Television',
      'Kabala Costain',
      'Zaria',
    ],
    'Ilorin': [
      'GRA',
      'Tanke',
      'Fate',
      'Adewole',
      'Taiwo Road',
      'Unity Road',
      'Challenge',
      'Sango',
      'Gaa Akanbi',
      'Pipeline',
      'Oke Odo',
      'Basin',
      'Agbo Oba',
      'Kulende',
      'Malete',
      'Airport Road',
    ],
    'Plateau': [
      'Rayfield',
      'Bukuru',
      'Jos North',
      'Jos South',
      'Terminus',
      'Tudun Wada',
      'Lamingo',
      'Rantya',
      'Hwolshe',
      'Zarmaganda',
      'Dadinkowa',
      'Anglo Jos',
      'Farin Gada',
      'GRA Jos',
      'Jenta',
      'Kwang',
    ],
    'Abia': [
      'Umuahia',
      'World Bank Estate',
      'Aba',
      'Ariaria',
      'Ogbor Hill',
      'Osisioma',
      'Faulks Road',
      'Brass',
      'Eziama',
      'Aba GRA',
      'Umuahia GRA',
      'Ibeku',
      'Ohafia',
      'Arochukwu',
    ],
  };

  /// All curated areas flattened across every supported city.
  static List<CityAreaOption> get allAreas => [
    for (final entry in areasByCity.entries)
      for (final area in entry.value)
        CityAreaOption(area: area, city: entry.key),
  ];

  /// Returns areas for a single [city] (empty if not found).
  static List<CityAreaOption> areasForCity(String city) {
    final normalized = city.trim().toLowerCase();
    for (final entry in areasByCity.entries) {
      if (entry.key.toLowerCase() == normalized) {
        return [
          for (final area in entry.value)
            CityAreaOption(area: area, city: entry.key),
        ];
      }
    }
    return const [];
  }

  /// Searches curated Nigerian areas instantaneously (0ms, offline).
  ///
  /// When [cityFilter] is set (e.g. `"Abuja"`), results are scoped to that
  /// city. Prefix matches rank ahead of substring matches.
  static List<CityAreaOption> search(String query, {String? cityFilter}) {
    final source = (cityFilter != null && cityFilter.trim().isNotEmpty)
        ? areasForCity(cityFilter)
        : allAreas;

    final q = query.trim().toLowerCase();
    if (q.isEmpty) return source;

    final prefixMatches = <CityAreaOption>[];
    final otherMatches = <CityAreaOption>[];

    for (final opt in source) {
      final areaLower = opt.area.toLowerCase();
      final labelLower = opt.displayLabel.toLowerCase();
      if (areaLower.startsWith(q)) {
        prefixMatches.add(opt);
      } else if (areaLower.contains(q) || labelLower.contains(q)) {
        otherMatches.add(opt);
      }
    }

    return [...prefixMatches, ...otherMatches];
  }
}
