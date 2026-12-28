import '../services/session.dart';

typedef DemoAccount = ({UserRole role, String name, String email, String password});

/// Akun contoh di server untuk mencoba aplikasi tanpa mendaftar. Sandinya memang untuk umum.
const List<DemoAccount> demoAccounts = [
  (role: UserRole.parent, name: 'Devi Anggraini', email: 'devi@dubidu.id', password: 'dubidu123'),
  (role: UserRole.teacher, name: 'Prasetyo Wibowo', email: 'pras@dubidu.id', password: 'dubidu123'),
  (role: UserRole.teacher, name: 'Ayas Sudigdo', email: 'ayas@dubidu.id', password: 'dubidu123'),
  (
    role: UserRole.psychologist,
    name: 'Amanda Putri',
    email: 'amanda@dubidu.id',
    password: 'dubidu123',
  ),
];
