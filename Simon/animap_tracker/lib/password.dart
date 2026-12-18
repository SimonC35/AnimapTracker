import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const _iterations = 10000;

/// Empreinte d'un mot de passe (PBKDF2-HMAC-SHA256) : elle permet de le
/// vérifier sans jamais l'enregistrer.
Uint8List hashPassword(
  String password,
  List<int> salt, {
  int iterations = _iterations,
}) {
  final hmac = Hmac(sha256, utf8.encode(password));
  var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final result = Uint8List.fromList(block);
  for (var i = 1; i < iterations; i++) {
    block = hmac.convert(block).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= block[j];
    }
  }
  return result;
}

/// Sel aléatoire : deux mots de passe identiques ont des empreintes différentes.
List<int> newSalt() {
  final random = Random.secure();
  return [for (var i = 0; i < 16; i++) random.nextInt(256)];
}
