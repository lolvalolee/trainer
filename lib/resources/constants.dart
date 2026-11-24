/// Numbers and strings used by more than one file.
///
/// The rule is simple: a value met twice moves here. Met once, it stays where
/// it lives, with a name that explains what it means.
library;

const String appName = 'Flutter Starter';

/// How long the splash lasts when initialisation finished sooner. Without that
/// lower bound the logo only manages to flash.
const Duration splashMinimumDuration = Duration(milliseconds: 800);

const double screenPadding = 20;
const double cardRadius = 16;
