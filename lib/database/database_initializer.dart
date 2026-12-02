import 'database_initializer_stub.dart'
    if (dart.library.io) 'database_initializer_native.dart'
    if (dart.library.html) 'database_initializer_web.dart';

export 'database_initializer_stub.dart'
    if (dart.library.io) 'database_initializer_native.dart'
    if (dart.library.html) 'database_initializer_web.dart';
