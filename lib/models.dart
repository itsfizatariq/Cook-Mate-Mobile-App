class Recipe {
  const Recipe({
    required this.id,
    required this.title,
    required this.category,
    required this.time,
    required this.level,
    required this.servings,
    required this.ingredients,
    required this.steps,
    required this.image,
    this.imageAlt = '',
    this.emoji = '',
    this.owner,
  });

  final String id;
  final String title;
  final String category;
  final int time;
  final String level;
  final int servings;
  final List<String> ingredients;
  final List<String> steps;
  final String image;
  final String imageAlt;
  final String emoji;
  final String? owner;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'time': time,
    'servings': servings,
    'level': level,
    'ingredients': ingredients,
    'steps': steps,
    'image': image,
    if (owner != null) 'owner': owner,
    if (emoji.isNotEmpty) 'emoji': emoji,
    if (imageAlt.isNotEmpty) 'imageAlt': imageAlt,
  };

  factory Recipe.fromJson(Map<String, dynamic> json) => Recipe(
    id: '${json['id'] ?? ''}',
    title: '${json['title'] ?? ''}',
    category: '${json['category'] ?? ''}',
    time: _toInt(json['time']),
    level: '${json['level'] ?? ''}',
    servings: _toInt(json['servings']),
    ingredients: _toStringList(json['ingredients']),
    steps: _toStringList(json['steps']),
    image: '${json['image'] ?? ''}',
    imageAlt: '${json['imageAlt'] ?? ''}',
    emoji: '${json['emoji'] ?? ''}',
    owner: json['owner'] == null ? null : '${json['owner']}',
  );

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  static List<String> _toStringList(dynamic value) {
    if (value is List) return value.map((e) => '$e').toList();
    return const [];
  }
}

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.email,
    this.salt,
    this.hash = '',
  });

  final String id;
  final String name;
  final String email;
  final String? salt;
  final String hash;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    if (salt != null) 'salt': salt,
    'hash': hash,
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: '${json['id'] ?? ''}',
    name: '${json['name'] ?? ''}',
    email: '${json['email'] ?? ''}',
    salt: json['salt'] == null ? null : '${json['salt']}',
    hash: '${json['hash'] ?? ''}',
  );
}

class Mark {
  const Mark({required this.type, this.previous});

  final String type;
  final String? previous;

  Map<String, dynamic> toJson() => {
    'type': type,
    if (previous != null) 'previous': previous,
  };

  factory Mark.fromJson(Map<String, dynamic> json) => Mark(
    type: '${json['type'] ?? ''}',
    previous: json['previous']?.toString(),
  );
}
