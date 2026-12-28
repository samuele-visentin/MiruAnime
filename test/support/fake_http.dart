import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers the requests of a [Dio] client without using the network.
class FakeHttp implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions request) _answer;
  final List<RequestOptions> requests = [];

  FakeHttp(this._answer);

  Dio createDio() => Dio()..httpClientAdapter = this;

  List<String> get urls =>
      requests.map((request) => request.uri.toString()).toList();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _answer(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody page(String body) => ResponseBody.fromString(
  body,
  200,
  headers: {
    Headers.contentTypeHeader: ['text/html; charset=utf-8'],
  },
);

ResponseBody json(String body, {int status = 200}) => ResponseBody.fromString(
  body,
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

ResponseBody redirect(String location, {String? cookie}) =>
    ResponseBody.fromString(
      '',
      302,
      headers: {
        'location': [location],
        if (cookie != null) 'set-cookie': [cookie],
      },
    );
