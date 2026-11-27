class AuthAccount {
  const AuthAccount(this.uid, this.email, {required this.verified});

  final String uid;
  final String email;
  final bool verified;
}
