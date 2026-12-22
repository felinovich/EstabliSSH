import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  LocaleFormats get formats => LocaleFormats(Localizations.localeOf(this));
}

class LocaleFormats {
  LocaleFormats(Locale locale)
    : region = Intl.canonicalizedLocale(locale.toString());
  final String region;
  String _resolve(bool Function(String) exists) =>
      Intl.verifiedLocale(region, exists, onFailure: (_) => 'es') ?? 'es';
  String get numbers => _resolve(NumberFormat.localeExists);
  String get dates => _resolve(DateFormat.localeExists);
  String timestamp(DateTime utc) =>
      DateFormat.yMd(dates).add_jms().format(utc.toLocal());
  String integer(int n) => NumberFormat.decimalPattern(numbers).format(n);
  String decimal(num n) => NumberFormat.decimalPatternDigits(
    locale: numbers,
    decimalDigits: 2,
  ).format(n);
  String percent(double ratio) =>
      NumberFormat.percentPattern(numbers).format(ratio);
  String bytes(int count) => '${integer(count)} B';
  String size(num count, {required bool binary}) {
    final units = binary
        ? ['B', 'KiB', 'MiB', 'GiB', 'TiB', 'PiB', 'EiB']
        : ['B', 'kB', 'MB', 'GB', 'TB', 'PB', 'EB'];
    final factor = binary ? 1024 : 1000;
    var i = 0;
    while (count >= factor && i < units.length - 1) {
      count /= factor;
      i++;
    }
    return '${decimal(count)} ${units[i]}';
  }

  String speed(double bytesPerSecond) =>
      '${size(bytesPerSecond, binary: false)}/s';
  String duration(Duration value) =>
      '${integer(value.inHours)} h ${integer(value.inMinutes.remainder(60))} min ${integer(value.inSeconds.remainder(60))} s';
  String? remaining(int bytesLeft, double rate) =>
      rate > 0 && rate.isFinite && bytesLeft >= 0
      ? duration(Duration(seconds: (bytesLeft / rate).ceil()))
      : null;
}
