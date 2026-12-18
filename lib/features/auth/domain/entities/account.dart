class Account {
  const Account({
    required this.uid,
    required this.email,
    required this.verified,
    this.suggestedName,
  });
  final String uid;
  final String? email;
  final bool verified;
  final String? suggestedName;
}
