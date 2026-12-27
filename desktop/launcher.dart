// desktop/launcher.dart
import 'dart:io';

void main() async {
  // 1. Localiza a pasta build/web ou web
  final exeDir = File(Platform.resolvedExecutable).parent;
  final currentDir = Directory.current;

  Directory? webDir;
  final candidates = [
    Directory('${exeDir.path}${Platform.pathSeparator}build${Platform.pathSeparator}web'),
    Directory('${exeDir.path}${Platform.pathSeparator}web_bundle'),
    Directory('${exeDir.path}${Platform.pathSeparator}web'),
    Directory('${currentDir.path}${Platform.pathSeparator}build${Platform.pathSeparator}web'),
    Directory('build${Platform.pathSeparator}web'),
  ];

  for (final dir in candidates) {
    if (await dir.exists() && await File('${dir.path}${Platform.pathSeparator}index.html').exists()) {
      webDir = dir;
      break;
    }
  }

  if (webDir == null) {
    stdout.writeln('Erro: Não foi possível encontrar a pasta build/web com o index.html compilado.');
    stdout.writeln('Execute "flutter build web" antes de iniciar.');
    exit(1);
  }

  final resolvedWebDir = webDir;

  // 2. Inicia o servidor HTTP em uma porta fixa dedicada ao Masmorra D10 (mantém persistência localStorage separada)
  HttpServer? server;
  int port = 28482;
  for (int p = 28482; p <= 28490; p++) {
    try {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, p);
      port = p;
      break;
    } catch (_) {
      // Tenta a próxima porta se a atual estiver ocupada
    }
  }
  server ??= await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  port = server.port;
  stdout.writeln('Masmorra D10 Desktop iniciado em http://127.0.0.1:$port');

  final mimeTypes = {
    'html': 'text/html; charset=utf-8',
    'js': 'application/javascript; charset=utf-8',
    'mjs': 'application/javascript; charset=utf-8',
    'json': 'application/json; charset=utf-8',
    'css': 'text/css; charset=utf-8',
    'wasm': 'application/wasm',
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'gif': 'image/gif',
    'svg': 'image/svg+xml',
    'ico': 'image/x-icon',
    'ttf': 'font/ttf',
    'otf': 'font/otf',
    'woff': 'font/woff',
    'woff2': 'font/woff2',
  };

  // Gerencia requisições HTTP
  server.listen((HttpRequest request) async {
    try {
      var reqPath = request.uri.path;
      if (reqPath == '/' || reqPath.isEmpty) {
        reqPath = '/index.html';
      }

      final cleanPath = reqPath.startsWith('/') ? reqPath.substring(1) : reqPath;
      final file = File('${resolvedWebDir.path}${Platform.pathSeparator}${cleanPath.replaceAll('/', Platform.pathSeparator)}');

      if (await file.exists()) {
        final extension = file.path.split('.').last.toLowerCase();
        final contentType = mimeTypes[extension] ?? 'application/octet-stream';

        request.response.headers.set('Content-Type', contentType);
        request.response.headers.set('Access-Control-Allow-Origin', '*');
        await file.openRead().pipe(request.response);
      } else {
        final indexFile = File('${resolvedWebDir.path}${Platform.pathSeparator}index.html');
        if (await indexFile.exists()) {
          request.response.headers.set('Content-Type', 'text/html; charset=utf-8');
          await indexFile.openRead().pipe(request.response);
        } else {
          request.response.statusCode = HttpStatus.notFound;
          request.response.close();
        }
      }
    } catch (e) {
      request.response.statusCode = HttpStatus.internalServerError;
      request.response.close();
    }
  });

  // 3. Localiza o Microsoft Edge para abrir como aplicativo de desktop
  final edgePaths = [
    r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
    r'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
  ];

  String? edgeExecutable;
  for (final path in edgePaths) {
    if (await File(path).exists()) {
      edgeExecutable = path;
      break;
    }
  }

  final appUrl = 'http://127.0.0.1:$port';
  final userDataDir = '${Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path}${Platform.pathSeparator}MasmorraD10_DesktopData';

  if (edgeExecutable != null) {
    stdout.writeln('Abrindo janela do aplicativo Masmorra D10 Desktop...');
    final process = await Process.start(
      edgeExecutable,
      [
        '--app=$appUrl',
        '--window-size=1240,860',
        '--user-data-dir=$userDataDir',
        '--disable-extensions',
        '--disable-plugins',
        '--app-title=Masmorra D10',
      ],
      mode: ProcessStartMode.normal,
    );

    await process.exitCode;
    exit(0);
  } else {
    stdout.writeln('Abrindo no navegador padrão...');
    await Process.run('cmd', ['/c', 'start', appUrl]);
  }
}
