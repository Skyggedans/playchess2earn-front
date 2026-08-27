/// The server refused the image itself.
///
/// Its own type because it is the one upload failure with a different sentence
/// behind it: the picture is wrong, and choosing another one fixes it. A
/// timeout or a 500 is the request failing, and telling somebody their photo is
/// the problem when it is not is worse than saying nothing.
class AvatarRejectedException implements Exception {
  const AvatarRejectedException();
}
