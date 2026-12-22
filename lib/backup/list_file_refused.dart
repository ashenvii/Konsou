/// Why a chosen file is not a list Konsou can bring in.
enum RefusedFile { notAList, mangaList, cutOff, newerKonsou }

/// The chosen file was not read. Nothing was written.
class ListFileRefused implements Exception {
  ListFileRefused(this.reason);

  final RefusedFile reason;

  @override
  String toString() => 'ListFileRefused: ${reason.name}';
}
