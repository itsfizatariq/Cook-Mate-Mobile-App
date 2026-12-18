part of 'store.dart';

extension AuthOps on AppStore {
  void switchAccount(Account? account) {
    clearUndo();
    if (account == null) {
      rawPut('user', null);
    } else {
      final profile = asJsonMap(readScope(account.id, 'profile', {}));
      rawPut('user', {
        'id': account.id,
        'email': account.email,
        'name': profile['name'] ?? account.name,
      });
    }
    notifyChange();
  }

  Future<String> _hashPassword(String password, String salt) {
    if (pbkdf2Iterations < 1000) {
      return Future<String>.value(
        pbkdf2Sha256(password, salt, pbkdf2Iterations),
      );
    }
    return compute(derivePasswordHash, [password, salt, '$pbkdf2Iterations']);
  }

  Future<AuthResult> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    var accountList = accounts;
    if (accountList.any((a) => a.email == email)) {
      return const AuthResult(
        fieldErrors: {
          'email':
              'This email already has an account on this browser. Log in or use a different email.',
        },
      );
    }
    try {
      final id = generateId();
      final salt = generateId();
      final hash = await _hashPassword(password, salt);
      accountList = accounts;
      if (accountList.any((a) => a.email == email)) {
        return const AuthResult(
          fieldErrors: {
            'email': 'This email already has an account on this browser.',
          },
        );
      }
      final account = Account(
        id: id,
        name: name,
        email: email,
        salt: salt,
        hash: hash,
      );
      _writeAccounts([...accountList, account]);
      writeScope(id, 'profile', {'name': name, 'email': email});
      switchAccount(account);
      return const AuthResult();
    } catch (_) {
      return const AuthResult(
        formError:
            'Could not access your demo account. Please check browser storage and try again.',
      );
    }
  }

  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final accountList = accounts;
      Account? account;
      for (final a in accountList) {
        if (a.email == email) {
          account = a;
          break;
        }
      }
      var hash = '';
      if (account != null) {
        if (account.salt != null) {
          hash = await _hashPassword(password, account.salt!);
        } else {
          hash = legacyPasswordHash(email, password);
        }
      }
      if (account == null || account.hash != hash) {
        return const AuthResult(
          fieldErrors: {
            'password':
                'Email or password is incorrect. Check both and try again.',
          },
        );
      }
      if (account.salt == null) {
        final salt = generateId();
        final upgraded = Account(
          id: account.id,
          name: account.name,
          email: account.email,
          salt: salt,
          hash: await _hashPassword(password, salt),
        );
        _writeAccounts(
          accountList.map((x) => x.id == upgraded.id ? upgraded : x).toList(),
        );
        switchAccount(upgraded);
      } else {
        switchAccount(account);
      }
      return const AuthResult();
    } catch (_) {
      return const AuthResult(
        formError:
            'Could not access your demo account. Please check browser storage and try again.',
      );
    }
  }

  void saveProfileName(String name) {
    final u = user;
    if (u == null) return;
    put('profile', {'name': name, 'email': u['email']});
    toast('Profile updated.');
  }
}
