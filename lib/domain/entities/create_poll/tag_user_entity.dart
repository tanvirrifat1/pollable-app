class TagUserEntity {
  final int id;
  final String username;
  final String name;
  final String phone;
  final String? image;

  const TagUserEntity({
    required this.id,
    required this.username,
    required this.name,
    required this.phone,
    required this.image,
  });
}