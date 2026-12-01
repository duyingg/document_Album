enum AlbumSkin {
  paper('纸蓝'),
  pine('松绿'),
  clay('暖棕');

  const AlbumSkin(this.label);
  final String label;
}

enum AlbumFontSize {
  small('小', .9),
  standard('标准', 1),
  large('大', 1.12),
  extraLarge('特大', 1.24);

  const AlbumFontSize(this.label, this.scale);
  final String label;
  final double scale;
}

class AlbumPreferences {
  const AlbumPreferences({
    this.nightMode = false,
    this.skin = AlbumSkin.paper,
    this.leftHanded = false,
    this.fontSize = AlbumFontSize.standard,
  });

  final bool nightMode;
  final AlbumSkin skin;
  final bool leftHanded;
  final AlbumFontSize fontSize;

  AlbumPreferences copyWith({
    bool? nightMode,
    AlbumSkin? skin,
    bool? leftHanded,
    AlbumFontSize? fontSize,
  }) => AlbumPreferences(
    nightMode: nightMode ?? this.nightMode,
    skin: skin ?? this.skin,
    leftHanded: leftHanded ?? this.leftHanded,
    fontSize: fontSize ?? this.fontSize,
  );

  factory AlbumPreferences.fromJson(Map<String, dynamic> json) =>
      AlbumPreferences(
        nightMode: json['nightMode'] == true,
        skin: AlbumSkin.values.firstWhere(
          (skin) => skin.name == json['skin'],
          orElse: () => AlbumSkin.paper,
        ),
        leftHanded: json['leftHanded'] == true,
        fontSize: AlbumFontSize.values.firstWhere(
          (size) => size.name == json['fontSize'],
          orElse: () => AlbumFontSize.standard,
        ),
      );

  Map<String, Object> toJson() => {
    'nightMode': nightMode,
    'skin': skin.name,
    'leftHanded': leftHanded,
    'fontSize': fontSize.name,
  };
}
