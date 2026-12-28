import 'package:dio/dio.dart';

const userAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:88.0) Gecko/20100101 Firefox/88.0';

/// Creates a client that gives up instead of waiting forever for a server that
/// doesn't answer.
Dio createDio() => Dio(
  BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
  ),
);

/// Client shared by everything that doesn't need its own cookies or
/// interceptors, so that connections are reused.
final Dio sharedDio = createDio();
