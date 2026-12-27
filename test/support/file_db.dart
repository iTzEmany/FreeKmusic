import 'dart:io';

import 'package:codecore/data/db/app_database.dart';
import 'package:drift/native.dart';

/// A database in a file without fsync: creating the schema commits once per table and index, tens of seconds on a busy disk.
AppDatabase fileDb(File file) => AppDatabase(NativeDatabase(file, setup: (db) => db.execute('PRAGMA synchronous = OFF')));
