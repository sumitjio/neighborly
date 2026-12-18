enum PostCategory {
  update('Updates'),
  question('Questions'),
  recommendation('Recommendations'),
  announcement('Announcements');

  const PostCategory(this.label);
  final String label;
}

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.communityId,
    required this.authorId,
    required this.author,
    required this.category,
    required this.text,
    required this.likes,
    required this.createdAt,
    this.imagePath,
  });

  final String id;
  final String communityId;
  final String authorId;
  final String author;
  final PostCategory category;
  final String text;
  final int likes;
  final DateTime? createdAt;
  final String? imagePath;
}

class PostComment {
  const PostComment({
    required this.id,
    required this.author,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String author;
  final String message;
  final DateTime? createdAt;
}

typedef FeedQuery = ({String communityId, PostCategory? category, int limit});
