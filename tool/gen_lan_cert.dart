// Generates a trusted development certificate for current LAN interfaces.
// Usage: dart run tool/gen_lan_cert.dart [router-resolved-domain]
import 'dart:io';

Future<void> main(List<String> arguments) async {
  const outputDirectory = '.certs';
  const certPath = '$outputDirectory/lan.pem';
  const keyPath = '$outputDirectory/lan-key.pem';
  final configuredHost = arguments.firstOrNull?.trim();

  if (configuredHost case final host? when host.isNotEmpty) {
    if (!_isValidHost(host)) {
      stderr.writeln('Invalid LAN host: $host');
      exitCode = 1;
      return;
    }
  }

  final localAddresses =
      (await NetworkInterface.list(
            includeLoopback: false,
            includeLinkLocal: false,
            type: InternetAddressType.IPv4,
          ))
          .expand((interface) => interface.addresses)
          .map((address) => address.address)
          .toSet()
          .toList()
        ..sort();

  if (localAddresses.isEmpty) {
    stderr.writeln(
      'No LAN IPv4 address found. The certificate will cover localhost only.',
    );
  }

  Directory(outputDirectory).createSync(recursive: true);
  Directory('$outputDirectory/nginx_temp').createSync(recursive: true);

  final hosts = <String>{
    'localhost',
    '127.0.0.1',
    '::1',
    ...localAddresses,
    if (configuredHost != null && configuredHost.isNotEmpty) configuredHost,
  }.toList();

  try {
    await _runMkcert(['-install']);
    await _runMkcert(['-cert-file', certPath, '-key-file', keyPath, ...hosts]);
  } on ProcessException catch (error) {
    stderr.writeln('Unable to run mkcert: ${error.message}');
    stderr.writeln('Install mkcert before launching the HTTPS debug profile.');
    exitCode = 1;

    return;
  }

  _reloadHttpsProxyIfRunning(outputDirectory);

  stdout.writeln('Generated LAN certificate for: ${hosts.join(', ')}');
  stdout.writeln(
    configuredHost == null || configuredHost.isEmpty
        ? 'Pass a router-resolved hostname to add it to the certificate.'
        : 'Open from a device: https://$configuredHost:8090',
  );
}

void _reloadHttpsProxyIfRunning(String outputDirectory) {
  final pidFile = File('$outputDirectory/lan_https_proxy.pid');

  if (!pidFile.existsSync()) {
    return;
  }

  final pid = int.tryParse(pidFile.readAsStringSync().trim());

  if (pid == null) {
    return;
  }

  if (Process.killPid(pid, ProcessSignal.sighup)) {
    stdout.writeln('Reloaded the running LAN HTTPS proxy certificate.');
  }
}

bool _isValidHost(String host) {
  return InternetAddress.tryParse(host) != null ||
      RegExp(
        r'^(?=.{1,253}$)(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)*[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$',
      ).hasMatch(host);
}

Future<void> _runMkcert(List<String> arguments) async {
  final process = await Process.start(
    'mkcert',
    arguments,
    mode: ProcessStartMode.inheritStdio,
  );

  final result = await process.exitCode;

  if (result != 0) {
    stderr.writeln('mkcert failed with exit code $result.');
    exit(result);
  }
}
