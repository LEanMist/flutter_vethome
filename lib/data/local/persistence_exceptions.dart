class LocalProfileConflictException implements Exception {
  const LocalProfileConflictException();
}

class PersistenceClearingException implements Exception {
  const PersistenceClearingException();

  @override
  String toString() =>
      'Aguarde a exclusão dos dados locais terminar antes de alterar o perfil.';
}

class PersistenceBlockedException implements Exception {
  const PersistenceBlockedException();

  @override
  String toString() =>
      'O armazenamento local está protegido contra alterações nesta sessão.';
}
