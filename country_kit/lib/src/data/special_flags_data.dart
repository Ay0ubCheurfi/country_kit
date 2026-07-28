import '../special_flag.dart';

/// The 29 non-ISO-3166-1 flags bundled in the shape asset packages, sorted by
/// English name — [SpecialFlags.search] breaks score ties by position in this
/// list, so the sort is a hard invariant (tested).
///
/// Codes come from the Untitled UI flag set. Names were identified from the
/// artwork; the set itself ships no name data (filenames are codes only).
const List<SpecialFlag> kSpecialFlags = [
  SpecialFlag(
    code: 'GE-AB',
    name: 'Abkhazia',
    nativeName: 'Аԥсны',
    // foldDiacritics folds Latin only, so Cyrillic native names need Latin
    // transliterations here to be searchable in Latin script.
    aliases: ['Apsny', 'Apkhazeti'],
    parentCode: 'GE',
  ),
  SpecialFlag(
    code: 'PT-20',
    name: 'Azores',
    nativeName: 'Açores',
    parentCode: 'PT',
  ),
  SpecialFlag(
    code: 'ES-IB',
    name: 'Balearic Islands',
    nativeName: 'Illes Balears',
    aliases: ['Islas Baleares', 'Baleares'],
    parentCode: 'ES',
  ),
  SpecialFlag(
    code: 'ES-BV',
    name: 'Basque Country',
    nativeName: 'Euskadi',
    aliases: ['Pais Vasco', 'Euskal Herria', 'Ikurrina'],
    parentCode: 'ES',
  ),
  SpecialFlag(
    code: 'CA-BC',
    name: 'British Columbia',
    aliases: ['Colombie-Britannique'],
    parentCode: 'CA',
  ),
  SpecialFlag(
    code: 'IC',
    name: 'Canary Islands',
    nativeName: 'Islas Canarias',
    aliases: ['Canarias', 'Canaries'],
    parentCode: 'ES',
  ),
  SpecialFlag(
    code: 'ES-CE',
    name: 'Ceuta',
    parentCode: 'ES',
  ),
  SpecialFlag(
    code: 'FR-COR',
    name: 'Corsica',
    nativeName: 'Corse',
    aliases: ['Corsu'],
    parentCode: 'FR',
  ),
  SpecialFlag(
    code: 'CL-EI',
    name: 'Easter Island',
    nativeName: 'Rapa Nui',
    aliases: ['Isla de Pascua'],
    parentCode: 'CL',
  ),
  SpecialFlag(
    code: 'EU',
    name: 'European Union',
    parentCode: null,
  ),
  // TODO(data): unidentified in the source icon set. Artwork: white field,
  // crowned blue shield with a red fess, gold scroll below, two supporters.
  SpecialFlag(
    code: 'FL-BR',
    name: 'FL-BR',
    parentCode: null,
  ),
  SpecialFlag(
    code: 'EC-W',
    name: 'Galapagos Islands',
    nativeName: 'Islas Galápagos',
    parentCode: 'EC',
  ),
  SpecialFlag(
    code: 'US-HI',
    name: 'Hawaii',
    nativeName: 'Hawaiʻi',
    parentCode: 'US',
  ),
  SpecialFlag(
    code: 'PT-30',
    name: 'Madeira',
    parentCode: 'PT',
  ),
  SpecialFlag(
    code: 'EA-ML',
    name: 'Melilla',
    // The source set uses EA (Ceuta and Melilla's exceptional reservation);
    // the ISO 3166-2 code is ES-ML.
    aliases: ['ES-ML'],
    parentCode: 'ES',
  ),
  SpecialFlag(
    code: 'XC',
    name: 'Northern Cyprus',
    nativeName: 'Kuzey Kıbrıs',
    aliases: ['TRNC', 'KKTC', 'Turkish Republic of Northern Cyprus'],
    parentCode: 'CY',
  ),
  SpecialFlag(
    code: 'US-MP',
    name: 'Northern Mariana Islands',
    aliases: ['Saipan', 'CNMI'],
    // MP is itself an ISO country; the source set filed its flag under US.
    parentCode: 'MP',
  ),
  SpecialFlag(
    code: 'GB-ORK',
    name: 'Orkney',
    aliases: ['Orkney Islands'],
    parentCode: 'GB',
  ),
  SpecialFlag(
    code: 'BQ-SA',
    name: 'Saba',
    parentCode: 'BQ',
  ),
  SpecialFlag(
    code: 'IT-88',
    name: 'Sardinia',
    nativeName: 'Sardegna',
    aliases: ['Sardigna'],
    parentCode: 'IT',
  ),
  SpecialFlag(
    code: 'GB-SCT',
    name: 'Scotland',
    nativeName: 'Alba',
    aliases: ['Saltire', "Saint Andrew's Cross"],
    parentCode: 'GB',
  ),
  SpecialFlag(
    code: 'IT-82',
    name: 'Sicily',
    nativeName: 'Sicilia',
    aliases: ['Trinacria'],
    parentCode: 'IT',
  ),
  SpecialFlag(
    code: 'BQ-SE',
    name: 'Sint Eustatius',
    aliases: ['Statia'],
    parentCode: 'BQ',
  ),
  SpecialFlag(
    code: 'XS',
    name: 'Somaliland',
    nativeName: 'Soomaaliland',
    parentCode: 'SO',
  ),
  SpecialFlag(
    code: 'XO',
    name: 'South Ossetia',
    nativeName: 'Хуссар Ирыстон',
    aliases: ['Khussar Iryston', 'Tskhinvali Region'],
    parentCode: 'GE',
  ),
  SpecialFlag(
    code: 'MD-SN',
    name: 'Transnistria',
    nativeName: 'Приднестровье',
    aliases: ['Pridnestrovie', 'Transdniestria'],
    parentCode: 'MD',
  ),
  // The source icon set ships this artwork as TB, but it is byte-identical
  // to TV.svg (Tuvalu) in every shape — an upstream bug. Kept so
  // CountryFlag.fromCode('TB') keeps rendering; named honestly.
  SpecialFlag(
    code: 'TB',
    name: 'Tuvalu (duplicate)',
    parentCode: 'TV',
  ),
  SpecialFlag(
    code: 'UN',
    name: 'United Nations',
    aliases: ['UNO'],
    parentCode: null,
  ),
  SpecialFlag(
    code: 'GB-WLS',
    name: 'Wales',
    nativeName: 'Cymru',
    aliases: ['Y Ddraig Goch', 'Welsh Dragon'],
    parentCode: 'GB',
  ),
];
