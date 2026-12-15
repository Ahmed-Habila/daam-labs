import 'dart:io';

bool isTlsFailure(Object error) => error is TlsException;
