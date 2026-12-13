/// 书架条目（本地库与远端同步后的统一模型）
class Book {
  Book({
    required this.id,
    required this.title,
    this.author = '',
    this.cover = '',
    this.abstract = '',
    this.lastChapter = '',
    this.wordCount = 0,
    this.cachedChapters = 0,
    this.totalChapters = 0,
    this.addedAt,
    this.lastReadAt,
    this.progress = 0.0,
    this.offlineComplete = false,
  });

  final String id;
  final String title;
  final String author;
  final String cover;
  final String abstract;
  final String lastChapter;
  final int wordCount;
  final int cachedChapters;
  final int totalChapters;
  final DateTime? addedAt;
  final DateTime? lastReadAt;
  final double progress;
  final bool offlineComplete;

  Book copyWith({
    String? title,
    String? author,
    String? cover,
    String? abstract,
    String? lastChapter,
    int? wordCount,
    int? cachedChapters,
    int? totalChapters,
    DateTime? lastReadAt,
    double? progress,
    bool? offlineComplete,
  }) =>
      Book(
        id: id,
        title: title ?? this.title,
        author: author ?? this.author,
        cover: cover ?? this.cover,
        abstract: abstract ?? this.abstract,
        lastChapter: lastChapter ?? this.lastChapter,
        wordCount: wordCount ?? this.wordCount,
        cachedChapters: cachedChapters ?? this.cachedChapters,
        totalChapters: totalChapters ?? this.totalChapters,
        addedAt: addedAt,
        lastReadAt: lastReadAt ?? this.lastReadAt,
        progress: progress ?? this.progress,
        offlineComplete: offlineComplete ?? this.offlineComplete,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'author': author,
        'cover': cover,
        'abstract': abstract,
        'lastChapter': lastChapter,
        'wordCount': wordCount,
        'cachedChapters': cachedChapters,
        'totalChapters': totalChapters,
        'addedAt': addedAt?.toIso8601String(),
        'lastReadAt': lastReadAt?.toIso8601String(),
        'progress': progress,
        'offlineComplete': offlineComplete,
      };

  static Book fromMap(Map<dynamic, dynamic> m) => Book(
        id: '${m['id'] ?? ''}',
        title: '${m['title'] ?? ''}',
        author: '${m['author'] ?? ''}',
        cover: '${m['cover'] ?? ''}',
        abstract: '${m['abstract'] ?? ''}',
        lastChapter: '${m['lastChapter'] ?? ''}',
        wordCount: (m['wordCount'] ?? 0) as int,
        cachedChapters: (m['cachedChapters'] ?? 0) as int,
        totalChapters: (m['totalChapters'] ?? 0) as int,
        addedAt: DateTime.tryParse('${m['addedAt'] ?? ''}'),
        lastReadAt: DateTime.tryParse('${m['lastReadAt'] ?? ''}'),
        progress: ((m['progress'] ?? 0) as num).toDouble(),
        offlineComplete: (m['offlineComplete'] ?? false) as bool,
      );
}

class Chapter {
  Chapter({
    required this.itemId,
    required this.title,
    this.index = 0,
    this.content = '',
    this.cachedAt,
  });

  final String itemId;
  final String title;
  final int index;
  final String content;
  final DateTime? cachedAt;

  bool get cached => content.isNotEmpty;

  Map<String, dynamic> toMap() => {
        'itemId': itemId,
        'title': title,
        'index': index,
        'content': content,
        'cachedAt': cachedAt?.toIso8601String(),
      };

  static Chapter fromMap(Map<dynamic, dynamic> m) => Chapter(
        itemId: '${m['itemId'] ?? ''}',
        title: '${m['title'] ?? ''}',
        index: (m['index'] ?? 0) as int,
        content: '${m['content'] ?? ''}',
        cachedAt: DateTime.tryParse('${m['cachedAt'] ?? ''}'),
      );
}

class Profile {
  Profile({this.tomatoId = '', this.nickname = '', this.avatar = '', this.loggedIn = false});

  final String tomatoId;
  final String nickname;
  final String avatar;
  final bool loggedIn;

  Profile copyWith({String? tomatoId, String? nickname, String? avatar, bool? loggedIn}) => Profile(
        tomatoId: tomatoId ?? this.tomatoId,
        nickname: nickname ?? this.nickname,
        avatar: avatar ?? this.avatar,
        loggedIn: loggedIn ?? this.loggedIn,
      );

  Map<String, dynamic> toMap() =>
      {'tomatoId': tomatoId, 'nickname': nickname, 'avatar': avatar, 'loggedIn': loggedIn};

  static Profile fromMap(Map<dynamic, dynamic> m) => Profile(
        tomatoId: '${m['tomatoId'] ?? ''}',
        nickname: '${m['nickname'] ?? ''}',
        avatar: '${m['avatar'] ?? ''}',
        loggedIn: (m['loggedIn'] ?? false) as bool,
      );
}
