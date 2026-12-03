class ColorTag {
  final String name;
  final int hex;
  const ColorTag(this.name, this.hex);

  Map<String, dynamic> toJson() => {'name': name, 'hex': hex};
  factory ColorTag.fromJson(Map<String, dynamic> j) =>
      ColorTag(j['name'] as String, (j['hex'] as num).toInt());
}

class PieceType {
  final String id;
  final String name;
  final String cat;
  final String rule;
  final String shape;
  final bool custom;
  const PieceType(this.id, this.name, this.cat, this.rule, this.shape, {this.custom = false});

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'cat': cat, 'rule': rule, 'shape': shape, 'custom': custom};
  factory PieceType.fromJson(Map<String, dynamic> j) => PieceType(
        j['id'] as String,
        j['name'] as String,
        j['cat'] as String,
        j['rule'] as String,
        j['shape'] as String,
        custom: (j['custom'] as bool?) ?? true,
      );
}

class Piece {
  String id;
  String name;
  String typeId;
  List<ColorTag> colors;
  List<String> tags;
  bool patterned;
  String status; // guardado | emUso | cesto
  int total;
  int since;
  int? lastUse;
  int? lastWash;
  String? rule;
  String? photoPath;

  /// Fotos além da principal ([photoPath]).
  List<String> morePhotos;
  String? shape;
  bool deleted;

  /// Todas as fotos, a principal primeiro.
  List<String> get photos => [if (photoPath != null) photoPath!, ...morePhotos];

  Piece({
    required this.id,
    required this.name,
    required this.typeId,
    required this.colors,
    List<String>? tags,
    this.patterned = false,
    this.status = 'guardado',
    this.total = 0,
    this.since = 0,
    this.lastUse,
    this.lastWash,
    this.rule,
    this.photoPath,
    this.shape,
    this.deleted = false,
    List<String>? morePhotos,
  })  : tags = tags ?? <String>[],
        morePhotos = morePhotos ?? <String>[];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'typeId': typeId,
        'colors': colors.map((c) => c.toJson()).toList(),
        'tags': tags,
        'patterned': patterned,
        'status': status,
        'total': total,
        'since': since,
        'lastUse': lastUse,
        'lastWash': lastWash,
        'rule': rule,
        'photoPath': photoPath,
        'morePhotos': morePhotos,
        'shape': shape,
        'deleted': deleted,
      };

  factory Piece.fromJson(Map<String, dynamic> j) => Piece(
        id: j['id'] as String,
        name: j['name'] as String,
        typeId: j['typeId'] as String,
        colors: ((j['colors'] as List?) ?? const [])
            .map((e) => ColorTag.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        tags: ((j['tags'] as List?) ?? const []).map((e) => e.toString()).toList(),
        patterned: (j['patterned'] as bool?) ?? false,
        status: (j['status'] as String?) ?? 'guardado',
        total: (j['total'] as num?)?.toInt() ?? 0,
        since: (j['since'] as num?)?.toInt() ?? 0,
        lastUse: (j['lastUse'] as num?)?.toInt(),
        lastWash: (j['lastWash'] as num?)?.toInt(),
        rule: j['rule'] as String?,
        photoPath: j['photoPath'] as String?,
        morePhotos: ((j['morePhotos'] as List?) ?? const []).map((e) => e.toString()).toList(),
        shape: j['shape'] as String?,
        deleted: (j['deleted'] as bool?) ?? false,
      );
}

class Look {
  String id;
  String name;
  List<String> occasions;
  bool fav;
  List<String> cima;
  List<String> baixo;
  String? calcado;
  List<String> acess;
  int uses;

  /// Cores principais escolhidas para o look (vazio = usa as cores das peças).
  List<ColorTag> colors;
  String? photoPath;

  Look({
    required this.id,
    required this.name,
    List<String>? occasions,
    this.fav = false,
    List<String>? cima,
    List<String>? baixo,
    this.calcado,
    List<String>? acess,
    this.uses = 0,
    List<ColorTag>? colors,
    this.photoPath,
  })  : occasions = occasions ?? <String>[],
        cima = cima ?? <String>[],
        baixo = baixo ?? <String>[],
        acess = acess ?? <String>[],
        colors = colors ?? <ColorTag>[];

  /// Ocasiões para exibir ("Trabalho, Festa").
  String get occasion => occasions.join(', ');

  List<String> pieceIds() {
    final out = <String>[];
    for (final id in [...cima, ...baixo, if (calcado != null) calcado!, ...acess]) {
      if (!out.contains(id)) out.add(id);
    }
    return out;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'occasions': occasions,
        'fav': fav,
        'cima': cima,
        'baixo': baixo,
        'calcado': calcado,
        'acess': acess,
        'uses': uses,
        'colors': colors.map((c) => c.toJson()).toList(),
        'photoPath': photoPath,
      };

  factory Look.fromJson(Map<String, dynamic> j) {
    List<String> ls(String k) => ((j[k] as List?) ?? const []).map((e) => e.toString()).toList();
    return Look(
      id: j['id'] as String,
      name: j['name'] as String,
      // Versões antigas tinham uma ocasião só, em 'occasion'.
      occasions: j['occasions'] is List
          ? ls('occasions')
          : [if ((j['occasion'] as String? ?? '').isNotEmpty) j['occasion'] as String],
      fav: (j['fav'] as bool?) ?? false,
      cima: ls('cima'),
      baixo: ls('baixo'),
      calcado: j['calcado'] as String?,
      acess: ls('acess'),
      uses: (j['uses'] as num?)?.toInt() ?? 0,
      colors: ((j['colors'] as List?) ?? const [])
          .map((e) => ColorTag.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      photoPath: j['photoPath'] as String?,
    );
  }
}

class UseLog {
  final String itemId;
  final int day;
  const UseLog(this.itemId, this.day);
  Map<String, dynamic> toJson() => {'itemId': itemId, 'day': day};
  factory UseLog.fromJson(Map<String, dynamic> j) =>
      UseLog(j['itemId'] as String, (j['day'] as num).toInt());
}

class LookLog {
  final String lookId;
  final int day;
  const LookLog(this.lookId, this.day);
  Map<String, dynamic> toJson() => {'lookId': lookId, 'day': day};
  factory LookLog.fromJson(Map<String, dynamic> j) =>
      LookLog(j['lookId'] as String, (j['day'] as num).toInt());
}

class Wash {
  final String itemId;
  final int day;
  final int uses;
  const Wash(this.itemId, this.day, this.uses);
  Map<String, dynamic> toJson() => {'itemId': itemId, 'day': day, 'uses': uses};
  factory Wash.fromJson(Map<String, dynamic> j) =>
      Wash(j['itemId'] as String, (j['day'] as num).toInt(), (j['uses'] as num).toInt());
}

class Removal {
  final String itemId;
  final String reason;
  final int day;
  const Removal(this.itemId, this.reason, this.day);
  Map<String, dynamic> toJson() => {'itemId': itemId, 'reason': reason, 'day': day};
  factory Removal.fromJson(Map<String, dynamic> j) => Removal(
      j['itemId'] as String, (j['reason'] as String?) ?? '', (j['day'] as num).toInt());
}

/// Um uso registrado: as peças vestidas num dia, ligadas a um look salvo
/// quando o uso veio de um look. É o que aparece no Histórico.
class Wear {
  final String id;
  int day;
  String? lookId;
  List<String> items;
  Wear({required this.id, required this.day, this.lookId, List<String>? items}) : items = items ?? <String>[];

  Map<String, dynamic> toJson() => {'id': id, 'day': day, 'lookId': lookId, 'items': items};
  factory Wear.fromJson(Map<String, dynamic> j) => Wear(
        id: j['id'] as String,
        day: (j['day'] as num).toInt(),
        lookId: j['lookId'] as String?,
        items: ((j['items'] as List?) ?? const []).map((e) => e.toString()).toList(),
      );
}

/// Último clima obtido (guardado para mostrar sem internet).
class WeatherData {
  final String city;
  final double lat;
  final double lon;
  final double? temp;
  final double? min;
  final double? max;
  final int? rain;
  final int? code;
  final int? at; // milissegundos desde a época

  const WeatherData({
    required this.city,
    required this.lat,
    required this.lon,
    this.temp,
    this.min,
    this.max,
    this.rain,
    this.code,
    this.at,
  });

  bool get hasData => temp != null;

  Map<String, dynamic> toJson() => {
        'city': city,
        'lat': lat,
        'lon': lon,
        'temp': temp,
        'min': min,
        'max': max,
        'rain': rain,
        'code': code,
        'at': at,
      };

  factory WeatherData.fromJson(Map<String, dynamic> j) {
    double? d(String k) => (j[k] as num?)?.toDouble();
    return WeatherData(
      city: (j['city'] as String?) ?? '',
      lat: d('lat') ?? 0,
      lon: d('lon') ?? 0,
      temp: d('temp'),
      min: d('min'),
      max: d('max'),
      rain: (j['rain'] as num?)?.toInt(),
      code: (j['code'] as num?)?.toInt(),
      at: (j['at'] as num?)?.toInt(),
    );
  }
}
